// Zen Browser custom preferences (curated from about:config)
// Place in ~/.zen/<profile>/user.js and restart Zen Browser.

// Custom userChrome.css support
user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);

// eduroam: use DoH IP endpoint directly to avoid SNI filtering on mozilla.cloudflare-dns.com
user_pref("network.trr.uri", "https://1.1.1.1/dns-query");

// Linux Wayland transparency & glass blur integration (Hyprland)
user_pref("zen.widget.linux.transparency", true);
user_pref("widget.wayland.opaque-region.enabled", false);

// Hardware video decoding (VA-API)
user_pref("media.ffmpeg.vaapi.enabled", true);

// Zen UI & compact mode
user_pref("zen.view.compact.enable-at-startup", true);
user_pref("zen.view.grey-out-inactive-windows", false);
user_pref("zen.view.show-newtab-button-top", false);
user_pref("zen.view.window.scheme", 0);
user_pref("zen.glance.activation-modifiers", "alt");
user_pref("zen.library.media.enabled", true);
user_pref("zen.developer-mode.unlocked", true);

// Sidebar behavior
user_pref("sidebar.position_start", false);
user_pref("sidebar.visibility", "hide-on-close");
