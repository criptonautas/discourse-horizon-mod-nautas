import Component from "@glimmer/component";
import { LinkTo } from "@ember/routing";
import { service } from "@ember/service";
import { apiInitializer } from "discourse/lib/api";
import dConcatClass from "discourse/ui-kit/helpers/d-concat-class";
import { i18n } from "discourse-i18n";
import ChannelTitle from "discourse/plugins/chat/api/channel-title";

// Phones: the chat opens on the public channels, and its tabs (direct messages among
// them) give way to the f-nav bar, so personal chats were out of sight. They go under
// the channels, with their own heading.
// The rows are ours: core's list (channels-list-direct) is no longer exported by the chat
// plugin, and importing it broke the page as it rendered. Only plugins/chat/api/* is safe.
// site.mobileView is read here, at render: core forbids it while the site initializes.
class DirectBelowPublic extends Component {
  @service chatChannelsManager;
  @service site;

  get channels() {
    return this.site.mobileView && !this.args.outletArgs.inSidebar
      ? this.chatChannelsManager.truncatedDirectMessageChannelsByPreference
      : [];
  }

  <template>
    {{#if this.channels.length}}
      <div class="chat-dms-below-channels">
        <h2 class="chat-dms-below-channels__title">
          {{i18n "chat.direct_messages.title"}}
        </h2>
        {{#each this.channels as |channel|}}
          <LinkTo
            class={{dConcatClass
              "chat-channel-row"
              (if channel.hasUnread "has-unread")
            }}
            @route="chat.channel"
            @models={{channel.routeModels}}
          >
            <div class="chat-channel-row__content is-dm">
              <ChannelTitle
                @channel={{channel}}
                @isUnread={{channel.hasUnread}}
                @isUrgent={{true}}
              />
            </div>
          </LinkTo>
        {{/each}}
      </div>
    {{/if}}
  </template>
}

export default apiInitializer((api) => {
  if (!api.getCurrentUser() || !api.container.lookup("service:chat")) {
    return;
  }

  api.renderInOutlet("below-public-chat-channels", DirectBelowPublic);
});
