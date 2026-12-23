import Component from "@glimmer/component";
import { action } from "@ember/object";
import { service } from "@ember/service";
import { apiInitializer } from "discourse/lib/api";
import DButton from "discourse/ui-kit/d-button";
import ChatHeaderIconUnreadIndicator from "discourse/plugins/chat/discourse/components/chat/header/icon/unread-indicator";

// Chat toggle at the top of the forum sidebar, replacing the sidebar's "chat" panel
// switch button (hidden in main.scss). Opening mirrors core's header chat icon
// (chat/header/icon.gjs), so drawer vs full page follows the user's preference;
// unlike that icon, a second press closes the drawer instead of going full page.
//
// In the AI bot's panel it gives way to the bot's "new question", drawn here instead of
// by the plugin (hidden in main.scss) so both match, under "back".
//
// The other panels (docs, profile, admin) open with their own "back" and search, so
// there it stays in the footer, next to the light/dark selector.
class SidebarChatToggle extends Component {
  @service appEvents;
  @service chat;
  @service chatChannelsManager;
  @service chatStateManager;
  @service currentUser;
  @service discovery;
  @service header;
  @service router;
  @service sidebarState;

  // On a category (or one of its topics) with its own chat channel, the button opens
  // that channel; a subcategory without one falls back to its parent's. Only channels
  // the client already knows: those the user follows, or all public ones for anonymous.
  get categoryChannel() {
    const category = this.router.currentRouteName?.startsWith("topic.")
      ? this.router.currentRoute.attributes?.category
      : this.discovery.category;
    if (!category) {
      return;
    }
    const channels = this.chatChannelsManager.channels.filter(
      (channel) => channel.isCategoryChannel
    );
    return [category.id, category.parent_category_id]
      .filter(Boolean)
      .map((id) => channels.find((channel) => channel.chatableId === id))
      .find(Boolean);
  }

  // Rendered in both places; each copy shows only in the panels it is for
  get inPlace() {
    const onTop = this.inAiPanel || this.sidebarState.showMainPanel;
    return onTop === !!this.args.top;
  }

  get inAiPanel() {
    return this.sidebarState.isCurrentPanel("ai-conversations");
  }

  // Only for who can open chat: without access (or with chat off in their
  // preferences) /chat bounced them to the homepage. Inside the full-page chat,
  // "back" at the top of its sidebar leads out (chat-sidebar-back.gjs).
  get showChatToggle() {
    const canOpen = this.currentUser
      ? this.chat.userCanChat
      : this.chat.anonymousUserCanViewPublicChat;
    return canOpen && !this.chatStateManager.isFullPageActive;
  }

  get isActive() {
    return this.chatStateManager.isActive;
  }

  // On a phone the sidebar is the hamburger dropdown, and it stayed open over the chat.
  // Through its own button, because that's what also releases the body scroll lock.
  closeHamburger() {
    if (this.header.hamburgerVisible) {
      document
        .querySelector(".header-sidebar-toggle button, #toggle-hamburger-menu")
        ?.click();
    }
  }

  // Same as discourse-ai's ai-bot-sidebar-new-conversation.gjs routeTo
  @action
  newQuestion() {
    this.closeHamburger();
    this.appEvents.trigger("discourse-ai:new-conversation-btn-clicked");

    if (this.router.currentRouteName !== "discourse-ai-bot-conversations") {
      this.router.transitionTo("/discourse-ai/ai-bot/conversations");
    } else {
      document.getElementById("ai-bot-conversations-input")?.focus();
    }
  }

  @action
  toggleChat() {
    this.closeHamburger();

    if (this.chatStateManager.isDrawerActive) {
      // same as the drawer's own close button (chat/navbar/close-drawer-button.gjs)
      this.chatStateManager.didCloseDrawer();
      this.chat.activeChannel = null;
    } else if (this.chatStateManager.isFullPageActive) {
      this.router.transitionTo(this.chatStateManager.lastKnownAppURL || "/");
    } else {
      if (this.chatStateManager.isDrawerPreferred) {
        this.chatStateManager.prefersDrawer();
      }
      const channel = this.categoryChannel;
      if (channel) {
        this.router.transitionTo("chat.channel", ...channel.routeModels);
      } else {
        this.router.transitionTo(
          this.chatStateManager.lastKnownChatURL || "/chat"
        );
      }
    }
  }

  <template>
    {{#if this.inPlace}}
      {{#if this.inAiPanel}}
        {{#if this.currentUser}}
          <DButton
            class="btn-default sidebar-chat-toggle
              {{if @top 'sidebar-chat-toggle--top'}}"
            @action={{this.newQuestion}}
            @icon="plus"
            @label="discourse_ai.ai_bot.conversations.new"
          />
        {{/if}}
      {{else if this.showChatToggle}}
        <DButton
          class="btn-default sidebar-chat-toggle
            {{if this.isActive 'sidebar-chat-toggle--active'}}
            {{if @top 'sidebar-chat-toggle--top'}}"
          @action={{this.toggleChat}}
          @icon="d-chat"
          @label="chat.title_capitalized"
          @title={{if this.isActive "chat.close" "chat.title_capitalized"}}
        >
          {{! counts and the user's indicator preference are read by the component itself;
      it reads currentUser.user_option, so anonymous visitors don't get it }}
          {{#if this.currentUser}}
            <ChatHeaderIconUnreadIndicator />
          {{/if}}
        </DButton>
      {{/if}}
    {{/if}}
  </template>
}

const TopChatToggle = <template><SidebarChatToggle @top={{true}} /></template>;

export default apiInitializer((api) => {
  // lookup returns undefined when the chat plugin is off. Not userCanChat: anonymous
  // visitors read public channels too, and open them from here.
  if (!api.container.lookup("service:chat")) {
    return;
  }

  api.renderInOutlet("before-sidebar-sections", TopChatToggle);
  api.renderInOutlet("sidebar-footer-actions", SidebarChatToggle);
});
