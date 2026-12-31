# GNOME のデスクトップ。
{
  config,
  lib,
  pkgs,
  ...
}:

{
  services.displayManager.gdm.enable = true;
  services.desktopManager.gnome.enable = true;

  # 日本語入力
  i18n.inputMethod = {
    enable = true;
    type = "ibus";
    ibus.engines = with pkgs.ibus-engines; [ mozc ];
  };

  # GNOME の入力ソース（キーボード配列はホストの設定に従う）の初期値
  programs.dconf.profiles.user.databases = [
    {
      settings."org/gnome/desktop/input-sources".sources = [
        (lib.gvariant.mkTuple [
          "xkb"
          config.services.xserver.xkb.layout
        ])
        (lib.gvariant.mkTuple [
          "ibus"
          "mozc-jp"
        ])
      ];
    }
  ];

  # Printing
  services.printing.enable = true;

  # Sound (PipeWire)
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  # GUI アプリ
  programs.firefox.enable = true;
  environment.systemPackages = with pkgs; [
    google-chrome
    alacritty
  ];
}
