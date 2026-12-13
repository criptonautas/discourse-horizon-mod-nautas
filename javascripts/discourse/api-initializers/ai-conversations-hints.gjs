import { trustHTML } from "@ember/template";
import { themePrefix } from "virtual:theme";
import { apiInitializer } from "discourse/lib/api";
import { i18n } from "discourse-i18n";

// What anonist can do, under the bot's input (discourse-ai has no outlet below it: this
// one sits above, and scss/main.scss moves it down with `order`). The text lives in
// locales/*.yml, so it's editable from Admin; the last line carries links.
const t = (key) =>
  trustHTML(i18n(themePrefix(`ai_conversations_hints.${key}`)));

const Hints = <template>
  <div class="ai-conversations-hints">
    <ul>
      <li>{{t "write"}}</li>
      <li>{{t "links"}}</li>
    </ul>
    <ul>
      <li>{{t "ask"}}</li>
      <li>{{t "chart"}}</li>
    </ul>
  </div>
</template>;

export default apiInitializer((api) => {
  api.renderInOutlet("ai-bot-conversations-above-input", Hints);
});
