import type { CollectionEntry } from "astro:content";

export const articleItem = (article: CollectionEntry<"articles">) => ({
  description: article.data.cardDescription,
  href: `/articles/${article.id}.html`,
  title: article.data.title,
});
