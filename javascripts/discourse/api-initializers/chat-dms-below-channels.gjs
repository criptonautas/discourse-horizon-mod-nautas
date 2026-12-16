import { apiInitializer } from "discourse/lib/api";
import { i18n } from "discourse-i18n";
import ChannelsListDirect from "discourse/plugins/chat/discourse/components/channels-list-direct";

// Phones: the chat opens on the public channels, and its tabs (direct messages among
// them) give way to the f-nav bar, so personal chats were out of sight. They go under
// the channels, with their own heading: core shows it on phones only when there are no
// public channels.
const DirectBelowPublic = <template>
  {{#unless @outletArgs.inSidebar}}
    <div class="chat-dms-below-channels">
      <h2 class="chat-dms-below-channels__title">
        {{i18n "chat.direct_messages.title"}}
      </h2>
      <ChannelsListDirect />
    </div>
  {{/unless}}
</template>;

export default apiInitializer((api) => {
  const site = api.container.lookup("service:site");
  if (
    !site.mobileView ||
    !api.getCurrentUser() ||
    !api.container.lookup("service:chat")
  ) {
    return;
  }

  api.renderInOutlet("below-public-chat-channels", DirectBelowPublic);
});
