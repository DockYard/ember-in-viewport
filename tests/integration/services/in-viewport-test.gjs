import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { hash } from '@ember/helper';
import { render, waitFor, waitUntil } from '@ember/test-helpers';
import { modifier } from 'ember-modifier';
import InViewportService from '#src/services/in-viewport.js';
import WatchedElement from '../../helpers/watched-element.gjs';
import { List } from '../../helpers/list.js';

module('Integration | Service | in-viewport', function (hooks) {
  setupRenderingTest(hooks);

  hooks.beforeEach(function () {
    this.owner.register('service:in-viewport', InViewportService);
    document.getElementById('ember-testing-container').scrollTop = 0;
  });

  module('watching an element', function () {
    test('an element in the viewport is entered', async function (assert) {
      await render(
        <template>
          <WatchedElement class="top" @options={{hash viewportSpy=true}}>
            Starts in view
          </WatchedElement>
        </template>,
      );

      await waitFor('.watched.top.active');
      assert.dom('.watched.top').hasClass('active');
    });

    test('an element outside the viewport is not entered', async function (assert) {
      await render(
        <template>
          <div class="far-below">
            <WatchedElement class="bottom" @options={{hash viewportSpy=true}}>
              Starts out of view
            </WatchedElement>
          </div>
        </template>,
      );

      assert.dom('.watched.bottom').hasClass('inactive');
    });

    test('an element is entered when scrolled into the viewport, and exited when scrolled out', async function (assert) {
      await render(
        <template>
          <WatchedElement class="top" @options={{hash viewportSpy=true}}>
            Starts in view
          </WatchedElement>
          <div class="far-below">
            <WatchedElement class="bottom" @options={{hash viewportSpy=true}}>
              Starts out of view
            </WatchedElement>
          </div>
        </template>,
      );

      await waitFor('.watched.top.active');
      assert.dom('.watched.bottom').hasClass('inactive');

      document.querySelector('.watched.bottom').scrollIntoView(false);

      await waitFor('.watched.bottom.active');
      await waitFor('.watched.top.inactive');
      assert.dom('.watched.bottom').hasClass('active');
      assert.dom('.watched.top').hasClass('inactive');
    });

    test('it accepts a partial viewportTolerance', async function (assert) {
      await render(
        <template>
          <WatchedElement @options={{hash viewportTolerance=(hash top=1)}}>
            template block text
          </WatchedElement>
        </template>,
      );

      await waitFor('.watched.active');
      assert.dom('.watched').hasText('template block text');
    });

    test('it accepts an intersectionThreshold', async function (assert) {
      await render(
        <template>
          <WatchedElement @options={{hash intersectionThreshold=1}}>
            template block text
          </WatchedElement>
        </template>,
      );

      await waitFor('.watched.active');
      assert.dom('.watched').hasText('template block text');
    });
  });

  module('infinite scrolling', function () {
    test('it loads more when the sentinel is scrolled into a scrollable area', async function (assert) {
      const list = new List();

      await render(
        <template>
          <div class="list infinity-container">
            <ul>
              {{#each list.items as |i|}}
                <li class="item">{{i}}</li>
              {{/each}}
            </ul>
            <WatchedElement
              class="sentinel"
              @options={{hash
                scrollableArea=".list"
                viewportSpy=true
                viewportTolerance=(hash top=1)
              }}
              @onEnter={{list.loadMore}}
            />
          </div>
        </template>,
      );

      assert.dom('.item').exists({ count: 10 });
      assert.dom('.sentinel').hasClass('inactive');

      document.querySelector('.sentinel').scrollIntoView(false);

      await waitUntil(() => list.items.length === 20);
      assert.dom('.item').exists({ count: 20 });
      await waitFor('.sentinel.inactive');
    });

    test('it loads more when scrolling left to right', async function (assert) {
      const list = new List();

      await render(
        <template>
          <div class="horizontal-list">
            <ul>
              {{#each list.items as |i|}}
                <li class="item">{{i}}</li>
              {{/each}}
              <WatchedElement
                class="sentinel"
                @options={{hash
                  scrollableArea=".horizontal-list"
                  viewportSpy=true
                  viewportTolerance=(hash right=100)
                  intersectionThreshold=1
                }}
                @onEnter={{list.loadMore}}
              />
            </ul>
          </div>
        </template>,
      );

      assert.dom('.item').exists({ count: 10 });
      assert.dom('.sentinel').hasClass('inactive');

      document.querySelector('.sentinel').scrollIntoView(false);

      await waitUntil(() => list.items.length === 20);
      assert.dom('.item').exists({ count: 20 });
    });

    test('it watches a custom element', async function (assert) {
      if (!window.customElements.get('custom-sentinel')) {
        window.customElements.define(
          'custom-sentinel',
          class extends HTMLElement {
            connectedCallback() {
              this.attachShadow({ mode: 'open' }).innerHTML =
                '<div style="width:100px;height:100px"></div>';
            }
          },
        );
      }
      const list = new List();
      const inViewport = this.owner.lookup('service:in-viewport');
      const watch = modifier((element) => {
        const { onEnter } = inViewport.watchElement(element, {
          viewportTolerance: { top: 200, right: 200, bottom: 200, left: 200 },
        });
        onEnter(list.loadMore);

        return () => inViewport.stopWatching(element);
      });

      await render(
        <template>
          <ul>
            {{#each list.items as |i|}}
              <li class="item">{{i}}</li>
            {{/each}}
          </ul>
          <custom-sentinel {{watch}}></custom-sentinel>
        </template>,
      );

      assert.dom('.item').exists({ count: 10 });

      document.querySelector('custom-sentinel').scrollIntoView(false);

      await waitUntil(() => list.items.length === 20);
      assert.dom('.item').exists({ count: 20 });
    });
  });
});
