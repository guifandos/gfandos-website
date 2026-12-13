<%
// One row per paper from data/publications.yml (see the comment at the top of
// that file). The listing options in the page (include, sort, max-items)
// decide which papers appear and in what order. The output is Markdown, so
// Pandoc renders it with the rest of the page.
//
// The author's own name is bolded here, not in the data. Only "Fandos G" is
// matched, so co-authors who share the surname are not bolded.
//
// Each reference carries the language it is written in (English unless the
// entry says lang: es), so a screen reader on a Spanish page reads it right.
const bold = (s) => String(s ?? '').replace(/\bFandos G\b/g, '**Fandos\u00a0G**');
const showDoi = typeof templateParams !== 'undefined' && templateParams.doi;
// First and last authorship, read from the author list: a small label after
// the journal. A list cut short with an ellipsis still ends with its last
// author, so the test holds for those too.
const role = (s) => {
  const a = String(s ?? '').split(',').map((x) => x.trim());
  const es = typeof templateParams !== 'undefined' && templateParams.es;
  if (a[0] === 'Fandos G') return es ? 'primer autor' : 'first author';
  if (a.length > 1 && a[a.length - 1] === 'Fandos G') return es ? 'último autor' : 'last author';
  return '';
};
%>
::: {.pubs}
<% for (const item of items) { %>
::: {.pub year="<%= item.year %>"}
[<%= item.year %>]{.year}

::: {.ref lang="<%= item.lang || 'en' %>"}
[<%= item.title %>](https://doi.org/<%- item.doi %>){.title}

<%- bold(item.authors) %>. *<%= item.journal %>*<% if (item.volume) { %> <%= item.volume %><% } %><% if (item.pages) { %>: <%= item.pages %><% } %><% if (role(item.authors)) { %> [<%= role(item.authors) %>]{.authorship<% if (typeof templateParams !== 'undefined' && templateParams.es) { %> lang="es"<% } %>}<% } %>
<% if (showDoi) { %>

[doi:<%= item.doi %>](https://doi.org/<%- item.doi %>){.doi}
<% } %>
:::
:::
<% } %>
:::
