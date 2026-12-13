export const siteConfig = {
  name: "Boat Menubar",
  strapline: "Boat for the macOS menu bar",
  description: "See remaining sandbox balance, rolling start limits, running sandboxes, and saved snapshots from your Mac.",
  repoUrl: "https://github.com/amxv/boat-menubar",
  faviconHref: "/favicon.svg",
  accentColor: "#263fa9",
  accentColorDark: "#9eaaff"
} as const;
export const docCategories = ["Start", "Guides"] as const;
export const primaryNav = [
  { href: "/docs", label: "Docs" },
  { href: siteConfig.repoUrl, label: "GitHub", external: true }
];
