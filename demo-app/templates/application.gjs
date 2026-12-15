import { hash } from '@ember/helper';
import { pageTitle } from 'ember-page-title';
import inViewport from '#src/modifiers/in-viewport.js';
import { InfiniteList } from '../infinite-list.js';

const list = new InfiniteList();

<template>
  {{pageTitle "ember-in-viewport"}}

  <h1>ember-in-viewport</h1>

  <p>Scroll down: a sentinel at the end of the list loads more items when it
    gets within 200px of the viewport.</p>

  <ul class="list">
    {{#each list.items as |item|}}
      <li class="item">Item {{item}}</li>
    {{/each}}
  </ul>

  <div
    class="sentinel"
    {{inViewport
      onEnter=list.loadMore
      viewportSpy=true
      viewportTolerance=(hash bottom=200)
    }}
  >
    Loading more…
  </div>
</template>
