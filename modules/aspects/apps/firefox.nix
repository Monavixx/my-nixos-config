{ den, ... }:
{
  den.aspects.firefox = {
    includes = [ den.aspects.nur ];
    homeManager =
      { pkgs, ... }:
      {
        programs.firefox = {
          enable = true;
          policies = {
            DisableTelemetry = true;
            DisablePocket = true;
            EnableTrackingProtection = {
              Value = true;
              Locked = true;
              Cryptomining = true;
              Fingerprinting = true;
            };
            OfferToSaveLoginsDefault = false;
          };
          profiles = {
            "default" = {
              id = 0;
              isDefault = true;

              settings = {
                "browser.aboutConfig.showWarning" = false;

                # telemetry off
                "toolkit.telemetry.enabled" = false;
                "datareporting.healthreport.uploadEnabled" = false;
                "datareporting.policy.dataSubmissionEnabled" = false;

                "extensions.autoDisableScopes" = 0;

                "signon.rememberSignons" = false;

                "dom.security.https_only_mode" = false;
                "dom.security.https_only_mode_pbm" = true;
                "dom.security.https_first" = true;

                #DNS
                "network.trr.mode" = 3;
                "network.trr.uri" = "https://dns.quad9.net/dns-query";

                #Sponsor
                "browser.newtabpage.activity-stream.showSponsoredTopSites" = false;
                "browser.newtabpage.activity-stream.showSponsored" = false;
                "browser.newtabpage.activity-stream.showSponsoredCheckboxes" = false;

                #Privacy
                "privacy.fingerprintingProtection" = true;
                "privacy.resistFingerprinting" = false;
                "privacy.fingerprintingProtection.overrides" = "+AllTargets,-CSSPrefersColorScheme";

                "layout.spellcheckDefault" = 2;
                "browser.tabs.closeWindowWithLastTab" = false;

              };
              extensions = {
                force = true;
                packages =
                  with pkgs.nur.repos.rycee.firefox-addons;
                  [
                    privacy-badger
                    bitwarden
                    darkreader
                  ]
                  ++ [ pkgs.nur.repos.natsukium.my-firefox-addons.adguard-adblocker ];
              };
            };
          };
        };
        xdg.mimeApps = {
          defaultApplications = {
            "text/html" = "firefox.desktop";
            "x-scheme-handler/http" = "firefox.desktop";
            "x-scheme-handler/https" = "firefox.desktop";
            "x-scheme-handler/about" = "firefox.desktop";
            "x-scheme-handler/unknown" = "firefox.desktop";
            "application/pdf" = "firefox.desktop";
          };
        };
        xdg.desktopEntries."firefox-private-window" = {
          name = "Firefox (Private window)";
          genericName = "Web Browser";
          exec = "firefox --private-window %U";
          icon = "firefox";
          terminal = false;
          categories = [
            "Network"
            "WebBrowser"
          ];
        };
      };
  };
}
