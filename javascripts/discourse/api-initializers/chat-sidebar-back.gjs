import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { getOwner } from "@ember/owner";
import { service } from "@ember/service";
import BackToForum from "discourse/components/sidebar/back-to-forum";
import { apiInitializer } from "discourse/lib/api";
import getURL from "discourse/lib/get-url";
import DButton from "discourse/ui-kit/d-button";

// The last page that was neither chat nor the bot. Each plugin keeps its own "back"
// URL, and each took the other for the forum: chat → bot → back led to chat, whose
// back led to the bot. This one skips both, so either back leaves to the forum.
class ForumURL {
  @tracked url = null;
}
const forumURL = new ForumURL();

// Full-page chat and the AI bot had no "back" at the top left, unlike docs, profile and
// admin: the same link, on phones too (their sidebar is the hamburger dropdown there).
// discourse-ai draws its own only when the bot is not in the header
// (ai_bot_add_to_header), so ours covers the other case. Sticky in scss/main.scss.
class SidebarBack extends Component {
  @service sidebarState;
  @service siteSettings;

  // Looked up, not injected: either plugin may be off.
  get chatStateManager() {
    return getOwner(this).lookup("service:chat-state-manager");
  }

  get aiManager() {
    return getOwner(this).lookup("service:ai-conversations-sidebar-manager");
  }

  // Chat by route too: coming from the bot, the panel can still be the bot's.
  get inChat() {
    return (
      this.chatStateManager?.isFullPageActive ||
      this.sidebarState.currentPanelKey === "chat"
    );
  }

  get inBot() {
    return (
      this.aiManager &&
      this.siteSettings.ai_bot_add_to_header &&
      this.sidebarState.currentPanelKey === "ai-conversations"
    );
  }

  get href() {
    if (this.inChat || this.inBot) {
      return getURL(forumURL.url || "/");
    }
  }

  <template>
    {{#if this.href}}
      <div class="chat-sidebar-back">
        <BackToForum @href={{this.href}} />
        {{! Core's row pairs "back" with this button, whose height sets the row; a hidden
        copy gives our row the same height and position. }}
        <DButton
          class="btn-transparent sidebar-toggle-all-sections chat-sidebar-back__spacer"
          @icon="angles-up"
          @disabled={{true}}
          aria-hidden="true"
          tabindex="-1"
        />
      </div>
    {{/if}}
  </template>
}

export default apiInitializer((api) => {
  // discourse-ai marks bot pages (its route and bot PMs) on routeDidChange, which runs
  // before page:changed, so the class is already there.
  api.onPageChange((url) => {
    const inBot = document.body.classList.contains(
      "has-ai-conversations-sidebar"
    );
    if (
      !inBot &&
      !url.startsWith("/chat") &&
      !url.startsWith("/discourse-ai")
    ) {
      forumURL.url = url;
    }
  });

  api.renderInOutlet("before-sidebar-sections", SidebarBack);
});
