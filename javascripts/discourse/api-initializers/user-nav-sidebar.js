import { apiInitializer } from "discourse/lib/api";
import scrollLock from "discourse/lib/scroll-lock";
import { MAIN_PANEL } from "discourse/lib/sidebar/panels";
import UserNavSidebarPanel, {
  isUserRoute,
  USER_NAV_PANEL,
} from "../lib/user-nav-sidebar";

// Profiles keep their sidebar after core removed it (discourse#47995): the panel in
// lib/user-nav-sidebar.js takes the sidebar on every user route and hands it back on
// the way out, as core's UserNavSidebarStateManager did. body.user-nav-panel-active
// hides the horizontal navs it replaces (scss/user.scss).
export default apiInitializer((api) => {
  api.addSidebarPanel(() => UserNavSidebarPanel);

  const router = api.container.lookup("service:router");
  const sidebarState = api.container.lookup("service:sidebar-state");
  const header = api.container.lookup("service:header");
  const mobileTabBar = api.container.lookup("service:mobile-tab-bar");

  let forcing = false;

  router.on("routeDidChange", () => {
    // With core's footer nav the menu follows the active tab, so it is left alone
    const active = isUserRoute(router.currentRoute) && !mobileTabBar?.enabled;
    document.body.classList.toggle("user-nav-panel-active", active);

    // Only on the way in, like core's route activate(): moving between tabs keeps it
    if (active && !forcing) {
      sidebarState.setPanel(USER_NAV_PANEL);
      sidebarState.setSeparatedMode();
      sidebarState.hideSwitchPanelButtons();
      sidebarState.isForcingSidebar = true;
      sidebarState.forcingSidebarPanel = USER_NAV_PANEL;

      if (sidebarState.sidebarHidden) {
        header.hamburgerVisible = false;
        scrollLock(false);
      }
    } else if (!active && sidebarState.forcingSidebarPanel === USER_NAV_PANEL) {
      // Chat, docs and the like have set their own panel by now
      if (sidebarState.currentPanelKey === USER_NAV_PANEL) {
        sidebarState.setPanel(MAIN_PANEL);
      }
      sidebarState.isForcingSidebar = false;
      sidebarState.forcingSidebarPanel = null;
    }

    forcing = active;
  });
});
