// Firefox, dressed as Safari. Copied into the profile by install.sh; Firefox reads it at every start.

user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true); // load chrome/userChrome.css
user_pref("browser.tabs.inTitlebar", 1);                 // tabs share the bar with the traffic lights
user_pref("browser.compactmode.show", true);
user_pref("browser.uidensity", 1);                       // compact toolbars, like Safari
user_pref("sidebar.verticalTabs", false);
user_pref("widget.gtk.rounded-bottom-corners.enabled", true); // round all four window corners
user_pref("widget.gtk.overlay-scrollbars.enabled", true);     // thin scrollbars that fade out
user_pref("general.smoothScroll.msdPhysics.enabled", true);   // momentum scrolling
user_pref("layout.css.prefers-color-scheme.content-override", 0); // websites in dark mode
user_pref("browser.theme.toolbar-theme", 0);
user_pref("browser.theme.content-theme", 0);
// no ads on the new-tab page
user_pref("browser.newtabpage.activity-stream.showSponsoredTopSites", false);
user_pref("browser.newtabpage.activity-stream.showSponsored", false);

// ---- clean start page: logo, search, one row of shortcuts, nothing else ----
user_pref("browser.startup.homepage", "about:home");
user_pref("browser.newtabpage.enabled", true);
user_pref("browser.newtabpage.activity-stream.showSearch", true);
user_pref("browser.newtabpage.activity-stream.feeds.topsites", true);
user_pref("browser.newtabpage.activity-stream.topSitesRows", 1);
user_pref("browser.newtabpage.activity-stream.feeds.section.topstories", false);
user_pref("browser.newtabpage.activity-stream.feeds.section.highlights", false);
user_pref("browser.newtabpage.activity-stream.section.highlights.includeBookmarks", false);
user_pref("browser.newtabpage.activity-stream.section.highlights.includeDownloads", false);
user_pref("browser.newtabpage.activity-stream.section.highlights.includePocket", false);
user_pref("browser.newtabpage.activity-stream.section.highlights.includeVisited", false);
user_pref("browser.newtabpage.activity-stream.showWeather", false);
user_pref("browser.newtabpage.activity-stream.system.showWeather", false);
user_pref("browser.newtabpage.activity-stream.feeds.weatherfeed", false);
user_pref("browser.newtabpage.activity-stream.feeds.snippets", false);
user_pref("browser.newtabpage.activity-stream.newtabWallpapers.enabled", false);
user_pref("browser.newtabpage.activity-stream.logowordmark.alwaysVisible", true);
user_pref("browser.toolbars.bookmarks.visibility", "never"); // the shortcuts row replaces the bookmarks bar
// the shortcuts themselves come from your bookmarks toolbar; firefox/install.sh adds them per machine
