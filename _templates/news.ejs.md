<%
// One row per item from data/news.yml. `when` is shown as written; `text` is
// Markdown and is emitted unescaped so Pandoc renders it (links, italics).
// Sorting and the number of items are set in the page's listing options.
%>
::: {.news}
<% for (const item of items) { %>
::: {.item}
[<%= item.when %>]{.when}

::: {.text}
<%- item.text %>
:::
:::
<% } %>
:::
