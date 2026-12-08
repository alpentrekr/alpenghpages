---
title: Home
---

# Welcome

A personal knowledgebase: notes and reference material on things I keep
having to look up twice.

## Sections

{% assign current = page.url %}
{% for item in site.navigation %}
  {% unless item.url == "/" %}
    {% assign prefix = item.url %}
    {% assign n = 0 %}
    {% for p in site.pages %}
      {% if p.url contains prefix and p.url != current and p.url != prefix %}
        {% assign n = n | plus: 1 %}
      {% endif %}
    {% endfor %}
    {% for f in site.static_files %}
      {% if f.path contains prefix %}
        {% unless f.extname == ".md" or f.extname == ".markdown" %}
          {% assign n = n | plus: 1 %}
        {% endunless %}
      {% endif %}
    {% endfor %}
- **[{{ item.title }}]({{ item.url | relative_url }})**{% if n > 0 %} — {{ n }} item{% if n > 1 %}s{% endif %}{% else %} — empty{% endif %}

  {% endunless %}
{% endfor %}

## Latest posts

{% if site.posts.size > 0 %}
<ul class="page-list">
  {% for post in site.posts limit: 5 %}
  <li>
    <a href="{{ post.url | relative_url }}">{{ post.title | default: post.slug }}</a>
    <small>{{ post.date | date: "%B %-d, %Y" }}</small>
  </li>
  {% endfor %}
</ul>
{% else %}
<p class="empty">Nothing published yet.</p>
{% endif %}

## Elsewhere

- [About this site]({{ "/about/" | relative_url }})
- [RSS feed]({{ "/feed.xml" | relative_url }})