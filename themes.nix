{ config, lib, ... }:
let
  home = config.home.homeDirectory;
  themeDir = "${home}/.config/desktop-themes";
  families = lib.filterAttrs (name: type: type == "regular" && lib.hasSuffix ".json" name) (
    builtins.readDir ./config/themes
  );
  palettes = lib.mapAttrs' (
    file: _:
    lib.nameValuePair (lib.removeSuffix ".json" file) (
      builtins.fromJSON (builtins.readFile (./config/themes + "/${file}"))
    )
  ) families;
  modes = [
    "dark"
    "light"
  ];
  isColor = value: builtins.isString value && builtins.match "#[0-9a-fA-F]{6}" value != null;
  rgb =
    color:
    lib.concatMapStringsSep ", "
      (offset: toString (lib.fromHexString (builtins.substring offset 2 color)))
      [
        1
        3
        5
      ];
  valuesFor =
    p: app:
    let
      defaults = {
        border_alpha = "aa";
        shadow_alpha = "ee";
        shadow_inactive_alpha = "88";
        window_opacity = "0.90";
        red_opacity = "0.25";
        red_opacity2 = "0.45";
        prompt_fg = p.colors.bg;
        transparency = "10";
        critical_fg = p.colors.cream;
        button_border = "transparent";
        shadow_opacity = "0.30";
        hover_opacity = "0.18";
        lock_fg = p.colors.accent;
        logout_border = p.colors.caramel;
        peach = p.colors.accent;
        brightness = "0.65";
        vibrancy = "0.2";
        time_shadow_passes = "2";
        time_shadow_size = "3";
        date_shadow_passes = "1";
        date_shadow_size = "2";
        placeholder = p.colors.dim;
        card = p.colors.bg1;
        export_bg = p.colors.bg;
      };
      values = p.colors // defaults // { icons = p.integrations.icons; } // (p.overrides.${app} or { });
      derived = lib.concatMap (
        key:
        lib.optional (isColor values.${key}) (
          lib.nameValuePair "${key}_hex" (lib.removePrefix "#" values.${key})
        )
        ++ lib.optional (isColor values.${key}) (lib.nameValuePair "${key}_rgb" (rgb values.${key}))
      ) (builtins.attrNames values);
    in
    values // builtins.listToAttrs derived;
  render =
    path: values:
    let
      keys = builtins.attrNames values;
      text = builtins.replaceStrings (map (key: "@${key}@") keys) (map (
        key: toString values.${key}
      ) keys) (builtins.readFile path);
    in
    assert lib.assertMsg (
      builtins.match ".*@[A-Za-z0-9_]+@.*" text == null
    ) "Unresolved theme token in ${toString path}";
    text;
  valid =
    family: p:
    assert lib.assertMsg (
      builtins.match "[a-z][a-z0-9_-]*" family != null
    ) "Invalid theme family: ${family}";
    assert lib.assertMsg (builtins.all isColor (
      builtins.attrValues p.colors
    )) "Theme colours must be #rrggbb";
    assert lib.assertMsg (
      builtins.length p.ansi == 16 && builtins.all isColor p.ansi
    ) "Theme needs 16 ANSI colours";
    p;
  variant =
    family: mode:
    let
      p = valid family palettes.${family}.${mode};
      text = app: path: render path (valuesFor p app);
      dir = "desktop-themes/${family}/${mode}";
      files = {
        "palette.json" = builtins.toJSON p.colors;
        "ghostty.conf" =
          "theme = dark:${themeDir}/${family}/dark/ghostty,light:${themeDir}/${family}/light/ghostty\n";
        "integrations.json" = builtins.toJSON (
          p.integrations // { pi = p.integrations.pi or "desktop-${family}-${mode}"; }
        );
        "hypr.lua" = text "hypr" ./config/themes/hypr.lua.in;
        "waybar.css" =
          text "waybar" ./config/waybar/colors.css.in + "\n@import \"${home}/.config/waybar/layout.css\";\n";
        "rofi.rasi" = text "rofi" ./config/rofi/theme.rasi.in;
        "dunstrc" = text "dunst" ./config/dunst/dunstrc.in;
        "wlogout.css" = text "wlogout" ./config/wlogout/style.css.in;
        "hyprlock.conf" = text "hyprlock" ./config/hypr/hyprlock.conf.in;
        "ghostty" =
          lib.concatImapStringsSep "\n" (index: color: "palette = ${toString (index - 1)}=${color}") p.ansi
          + "\nbackground = ${p.colors.bg}\nforeground = ${p.colors.fg}\ncursor-color = ${p.colors.accent}\ncursor-text = ${p.colors.bg}\nselection-background = ${p.colors.sel}\nselection-foreground = ${
            if mode == "dark" then p.colors.cream else p.colors.fg
          }\n";
      };
    in
    lib.mapAttrsToList (file: content: lib.nameValuePair "${dir}/${file}" { text = content; }) files;
  piVariant =
    family: mode:
    let
      p = valid family palettes.${family}.${mode};
      name = p.integrations.pi or "desktop-${family}-${mode}";
    in
    assert lib.assertMsg (
      builtins.match "[a-z][a-z0-9_-]*" name != null
    ) "Invalid Pi theme name: ${name}";
    lib.nameValuePair ".pi/agent/themes/${name}.json" {
      text = render (./config/themes + "/pi-${mode}.json.in") ((valuesFor p "pi") // { pi_name = name; });
    };
  piFiles = lib.concatMap (family: map (piVariant family) modes) (builtins.attrNames palettes);
  piNames = map (entry: entry.name) piFiles;
in
assert lib.assertMsg (
  builtins.length piNames == builtins.length (lib.unique piNames)
) "Pi theme names must be unique across families and modes";
{
  xdg.configFile =
    builtins.listToAttrs (
      lib.concatMap (family: lib.concatMap (variant family) modes) (builtins.attrNames palettes)
    )
    // {
      "waybar/style.css".text = ''@import "../desktop-theme/waybar.css";'';
      "dunst/dunstrc".source =
        config.lib.file.mkOutOfStoreSymlink "${home}/.config/desktop-theme/dunstrc";
      "wlogout/style.css".source =
        config.lib.file.mkOutOfStoreSymlink "${home}/.config/desktop-theme/wlogout.css";
      "hypr/hyprlock.conf".source =
        config.lib.file.mkOutOfStoreSymlink "${home}/.config/desktop-theme/hyprlock.conf";
    };
  home.file = builtins.listToAttrs piFiles;

  # ponytail: prepare all variants at activation; switching only selects files, no rebuild.
  home.activation.desktopTheme = lib.hm.dag.entryBetween [ "onFilesChange" ] [ "linkGeneration" ] ''
    (
      # Desktop tools are system packages; activation normally has a restricted PATH.
      export PATH="/usr/bin:$PATH"
      unset LD_LIBRARY_PATH
      "$HOME/.config/hypr/scripts/theme.sh" prepare
      if [ -n "''${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
        "$HOME/.config/hypr/scripts/theme.sh" apply
        /usr/bin/hyprctl reload || true
      fi
    )
  '';
}
