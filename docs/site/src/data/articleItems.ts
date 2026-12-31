import type { CollectionEntry } from "astro:content";

/** Formats a "2026-06" snapshot month as "June 2026". */
export const formatMonth = (month: string) =>
  new Date(`${month}-01T00:00:00Z`).toLocaleDateString("en-US", {
    month: "long",
    timeZone: "UTC",
    year: "numeric",
  });

export const articleItem = (article: CollectionEntry<"articles">) => ({
  description: article.data.cardDescription,
  href: `/articles/${article.id}.html`,
  month: article.data.snapshot?.month,
  title: article.data.title,
});
