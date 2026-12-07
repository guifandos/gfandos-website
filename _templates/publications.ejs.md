<%
// One row per paper from data/publications.yml (see the comment at the top of
// that file). The listing options in the page (include, sort, max-items)
// decide which papers appear and in what order. The output is Markdown, so
// Pandoc renders it with the rest of the page.
//
// The author's own name is bolded here, not in the data. Only "Fandos G" is
// matched, so co-authors who share the surname are not bolded.
const bold = (s) => String(s ?? '').replace(/\bFandos G\b/g, '**Fandos\u00a0G**');
const showDoi = typeof templateParams !== 'undefined' && templateParams.doi;
%>
::: {.pubs}
<% for (const item of items) { %>
::: {.pub year="<%= item.year %>"}
[<%= item.year %>]{.year}

::: {.ref}
[<%= item.title %>](https://doi.org/<%- item.doi %>){.title}

<%- bold(item.authors) %>. *<%= item.journal %>*<% if (item.volume) { %> <%= item.volume %><% } %><% if (item.pages) { %>: <%= item.pages %><% } %>
<% if (showDoi) { %>

[doi:<%= item.doi %>](https://doi.org/<%- item.doi %>){.doi}
<% } %>
:::
:::
<% } %>
:::
