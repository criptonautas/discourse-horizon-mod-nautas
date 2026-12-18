import Component from "@glimmer/component";
import { getOwner } from "@ember/owner";
import { service } from "@ember/service";
import { trustHTML } from "@ember/template";
import { themePrefix } from "virtual:theme";
import { apiInitializer } from "discourse/lib/api";
import { slugify } from "discourse/lib/utilities";
import I18n from "discourse-i18n";

// What the selected agent can do, under the bot's input (discourse-ai has no outlet below
// it: this one sits above, and scss/main.scss moves it down with `order`).
// Each agent's lines live in locales/*.yml under its id, editable from Admin and with
// links; an agent without them shows its own description from Admin → AI → Agents.
class Hints extends Component {
  @service currentUser;

  get agent() {
    const agents = this.currentUser?.ai_enabled_agents || [];
    // The selector reports the agent by name, or by its slug, as a page query param
    const param = getOwner(this).lookup(
      "controller:discourse-ai-bot-conversations"
    )?.agent;

    if (!param) {
      return agents.length === 1 ? agents[0] : null;
    }
    return agents.find((a) => a.name === param || slugify(a.name) === param);
  }

  get lines() {
    const agent = this.agent;
    if (!agent) {
      return [];
    }

    // The block in the user's language, else the site's, else English
    const block = I18n.findTranslationWithFallback(
      themePrefix(`ai_conversations_hints.agents.${agent.id}`),
      {}
    );
    if (block && typeof block === "object") {
      return Object.values(block).map((line) => trustHTML(line));
    }

    // Admin text, not markup: rendered as plain text
    return (agent.description || "")
      .split("\n")
      .map((line) => line.trim())
      .filter(Boolean);
  }

  <template>
    {{#if this.lines.length}}
      <div class="ai-conversations-hints">
        <ul>
          {{#each this.lines as |line|}}
            <li>{{line}}</li>
          {{/each}}
        </ul>
      </div>
    {{/if}}
  </template>
}

export default apiInitializer((api) => {
  api.renderInOutlet("ai-bot-conversations-above-input", Hints);
});
