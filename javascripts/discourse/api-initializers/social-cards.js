import { themePrefix } from "virtual:theme";
import { apiInitializer } from "discourse/lib/api";
import { i18n } from "discourse-i18n";

// Tweets and Reddit/Redlib links as the blog's own card (ghost-headline-theme-nautas,
// tweet-embed.js and redlib-embed.js): no X or Reddit widget, our frame, Reddit
// always through Redlib, tweets to twitter.com. Styles in scss/social-cards.scss.
//
// What the forum leaves to turn: a tweet onebox fails and stays a bare a.onebox;
// a Redlib link is followed to its Authentik login and oneboxed as that page,
// whose state token still names the Redlib URL it came from.
const REDLIB = "rd.criptonautas.co";
const AUTH = "auth.criptonautas.co";

const ICON_X =
  '<svg viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><path d="M18.244 2.25h3.308l-7.227 8.26 8.502 11.24H16.17l-5.214-6.817L4.99 21.75H1.68l7.73-8.835L1.254 2.25H8.08l4.713 6.231zm-1.161 17.52h1.833L7.084 4.126H5.117z"/></svg>';
const ICON_OUT =
  '<svg viewBox="0 0 256 256" fill="currentColor" aria-hidden="true"><path d="M224,104a8,8,0,0,1-16,0V59.32l-66.33,66.34a8,8,0,0,1-11.32-11.32L196.68,48H152a8,8,0,0,1,0-16h64a8,8,0,0,1,8,8Zm-40,24a8,8,0,0,0-8,8v72H48V80h72a8,8,0,0,0,0-16H48A16,16,0,0,0,32,80V208a16,16,0,0,0,16,16H176a16,16,0,0,0,16-16V136A8,8,0,0,0,184,128Z"/></svg>';

// Web links only: the login's state is text anyone can write, javascript: included.
function parse(value) {
  try {
    const url = new URL(value);
    return /^https?:$/.test(url.protocol) ? url : null;
  } catch {
    return null;
  }
}

// The Redlib URL an Authentik login was sent from: its state is a JWT whose
// payload carries it as "redirect".
function fromAuth(url) {
  const state = url.searchParams.get("state");
  try {
    const payload = state.split(".")[1].replace(/-/g, "+").replace(/_/g, "/");
    return parse(JSON.parse(atob(payload)).redirect);
  } catch {
    return null;
  }
}

function redlib(url) {
  if (url.hostname === AUTH) {
    url = fromAuth(url);
  }
  if (
    !url ||
    (url.hostname !== REDLIB && !/(^|\.)reddit\.com$/i.test(url.hostname))
  ) {
    return null;
  }
  url.protocol = "https:";
  url.hostname = REDLIB;
  url.port = "";
  return url;
}

function tweet(url) {
  if (!/(^|\.)(twitter|x)\.com$/i.test(url.hostname)) {
    return null;
  }
  const match = url.pathname.match(/^\/(\w{1,15})\/status(?:es)?\/(\d+)/);
  return match && { user: match[1], id: match[2] };
}

// Snowflake ids carry the time; older ones (before November 2010) do not.
function tweetDate(id) {
  if (id.length < 15) {
    return "";
  }
  const time = Number(BigInt(id) / 4194304n) + 1288834974657;
  return new Date(time).toLocaleDateString(
    document.documentElement.lang || "es",
    {
      year: "numeric",
      month: "short",
      day: "numeric",
    }
  );
}

function card({ href, mark, who, source, title, action, kind }) {
  const aside = document.createElement("aside");
  aside.className = `social-card social-card--${kind}`;
  const link = document.createElement("a");
  link.className = "social-card__link";
  link.href = href;
  link.target = "_blank";
  link.rel = "noopener noreferrer";
  link.innerHTML = `<span class="social-card__meta"><span class="social-card__who"><span class="social-card__mark"></span><span class="social-card__name"></span></span><span class="social-card__source"></span></span><span class="social-card__title"></span><span class="social-card__footer"><span></span><span class="social-card__arrow">${ICON_OUT}</span></span>`;
  const markEl = link.querySelector(".social-card__mark");
  kind === "tweet" ? (markEl.innerHTML = ICON_X) : (markEl.textContent = mark);
  link.querySelector(".social-card__name").textContent = who;
  link.querySelector(".social-card__source").textContent = source;
  const titleEl = link.querySelector(".social-card__title");
  titleEl.textContent = title;
  titleEl.hidden = !title;
  link.querySelector(".social-card__footer > span").textContent = action;
  aside.appendChild(link);
  return aside;
}

function redlibCard(url) {
  let route = url.pathname;
  try {
    route = decodeURIComponent(route);
  } catch {}
  const who = route.match(/^\/(r|u|user)\/([^/]+)/);
  const slug = route.match(/^\/r\/[^/]+\/comments\/[^/]+\/([^/]+)/);
  const mark = who && who[1] !== "r" ? "u/" : "r/";
  return card({
    kind: "redlib",
    href: url.href,
    mark,
    who: who ? who[2] : "",
    source: REDLIB,
    title: slug ? slug[1].replace(/_/g, " ") : who ? mark + who[2] : url.href,
    action: i18n(themePrefix("social_cards.view_redlib")),
  });
}

function tweetCard(post) {
  return card({
    kind: "tweet",
    href: `https://twitter.com/${post.user}/status/${post.id}`,
    who: `@${post.user}`,
    source: tweetDate(post.id),
    title: "",
    action: i18n(themePrefix("social_cards.view_twitter")),
  });
}

function cardFor(value) {
  const url = parse(value);
  if (!url) {
    return null;
  }
  const post = tweet(url);
  if (post) {
    return tweetCard(post);
  }
  const red = redlib(url);
  return red && redlibCard(red);
}

export default apiInitializer((api) => {
  api.decorateCookedElement(
    (element) => {
      // Oneboxes the forum built: a Reddit page or a Redlib login.
      element
        .querySelectorAll("aside.onebox[data-onebox-src]")
        .forEach((box) => {
          const made = cardFor(box.dataset.oneboxSrc);
          if (made) {
            box.replaceWith(made);
          }
        });
      // Oneboxes that failed: the bare link alone in its paragraph.
      element.querySelectorAll("p > a.onebox[href]").forEach((link) => {
        const paragraph = link.parentElement;
        if (paragraph.textContent.trim() !== link.textContent.trim()) {
          return;
        }
        const made = cardFor(link.href);
        if (made) {
          paragraph.replaceWith(made);
        }
      });
    },
    { id: "nautas-social-cards" }
  );
});
