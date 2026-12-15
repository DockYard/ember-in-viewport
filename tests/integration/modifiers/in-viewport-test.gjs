import { module, test } from 'qunit';
import { setupRenderingTest } from 'ember-qunit';
import { hash } from '@ember/helper';
import { tracked } from '@glimmer/tracking';
import { render, scrollTo, settled, waitUntil } from '@ember/test-helpers';
import inViewport from '#src/modifiers/in-viewport.js';
import InViewportService from '#src/services/in-viewport.js';
import { List } from '../../helpers/list.js';

module('Integration | Modifier | in-viewport', function (hooks) {
  setupRenderingTest(hooks);

  hooks.beforeEach(function () {
    document.getElementById('ember-testing-container').scrollTop = 0;
  });

  test('it invokes the given `onEnter` and `onExit` callbacks passing the element and the intersectionObserverEntry', async function (assert) {
    assert.expect(4);
    const onEnter = (el, intersectionObserverEntry) => {
      assert.dom(el).hasText('Four');
      assert.ok(
        Math.abs(intersectionObserverEntry.intersectionRatio - 1) < 0.05,
        'It receives an intersectionObserverEntry',
      );
    };
    const onExit = (el, intersectionObserverEntry) => {
      assert.dom(el).hasText('One');
      assert.ok(
        Math.abs(intersectionObserverEntry.intersectionRatio - 0.411) < 0.05,
        'It receives an intersectionObserverEntry',
      );
    };

    await render(
      <template>
        <div class="callbacks-wrapper" id="wrapper">
          <div
            class="callbacks-item"
            {{inViewport
              onExit=onExit
              intersectionThreshold=0.5
              viewportSpy=true
            }}
          >One</div>
          <div class="callbacks-item">Two</div>
          <div class="callbacks-item">Three</div>
          <div
            class="callbacks-item"
            {{inViewport
              onEnter=onEnter
              intersectionThreshold=0.5
              viewportSpy=true
            }}
          >Four</div>
        </div>
      </template>,
    );

    await scrollTo('#wrapper', 0, 60);
    await new Promise((r) => setTimeout(r, 150));
    await scrollTo('#wrapper', 0, 260);
    await new Promise((r) => setTimeout(r, 150));
  });

  test('it keeps loading while the sentinel re-enters (viewportSpy=true)', async function (assert) {
    const list = new List();
    let isSentinelVisible = false;
    const onEnter = () => {
      isSentinelVisible = true;
      list.loadMore();
    };
    const onExit = () => (isSentinelVisible = false);

    await render(
      <template>
        <ul class="infinity-container">
          {{#each list.items as |i|}}
            <li class="item infinity-item-{{i}}">{{i}}</li>
          {{/each}}
          <div
            class="sentinel"
            {{inViewport
              onEnter=onEnter
              onExit=onExit
              viewportTolerance=(hash bottom=300)
              scrollableArea=".infinity-container"
              viewportSpy=true
            }}
          ></div>
        </ul>
      </template>,
    );

    assert.dom('.item').exists({ count: 10 }, 'has items to start');

    document.querySelector('.infinity-item-9').scrollIntoView(false);
    await waitUntil(() => list.items.length === 20, {
      timeoutMessage: 'did not load the second page in time',
    });
    await settled();
    assert.dom('.item').exists({ count: 20 });
    await waitUntil(() => !isSentinelVisible, {
      timeoutMessage: 'sentinel did not leave the viewport',
    });

    document.querySelector('.infinity-item-19').scrollIntoView(false);
    await waitUntil(() => list.items.length === 30, {
      timeoutMessage: 'did not load the third page in time',
    });
    await settled();
    assert.dom('.item').exists({ count: 30 });
  });

  test('it only fires `onEnter` once without viewportSpy', async function (assert) {
    let enterCount = 0;
    const onEnter = () => enterCount++;

    await render(
      <template>
        <div class="infinity-container">
          <div class="item"></div>
          <div class="item"></div>
          <div class="item"></div>
          <div class="sentinel" {{inViewport onEnter=onEnter}}></div>
        </div>
      </template>,
    );

    const container = document.querySelector('.infinity-container');

    document.querySelector('.sentinel').scrollIntoView(false);
    await waitUntil(() => enterCount === 1);

    container.scrollTop = 0;
    await new Promise((r) => setTimeout(r, 100));
    document.querySelector('.sentinel').scrollIntoView(false);
    await new Promise((r) => setTimeout(r, 100));

    assert.strictEqual(enterCount, 1);
  });

  test('it works with the requestAnimationFrame fallback', async function (assert) {
    this.owner.register('service:in-viewport', InViewportService);
    this.owner.lookup('service:in-viewport').viewportUseIntersectionObserver =
      false;
    const list = new List();

    await render(
      <template>
        <ul class="infinity-container">
          {{#each list.items as |i|}}
            <li class="item infinity-item-{{i}}">{{i}}</li>
          {{/each}}
          <div
            id="raf-sentinel"
            class="sentinel"
            {{inViewport
              onEnter=list.loadMore
              viewportTolerance=(hash bottom=300)
              scrollableArea=".infinity-container"
              viewportSpy=true
            }}
          ></div>
        </ul>
      </template>,
    );

    assert.dom('.item').exists({ count: 10 }, 'has items to start');

    document.querySelector('.infinity-item-9').scrollIntoView(false);
    await waitUntil(() => list.items.length === 20, {
      timeoutMessage: 'did not load the second page in time',
    });
    await settled();
    assert.dom('.item').exists({ count: 20 });
  });

  module('lifecycle', function (hooks) {
    hooks.beforeEach(function () {
      this.owner.register('service:in-viewport', InViewportService);
      const service = this.owner.lookup('service:in-viewport');
      this.watched = [];
      this.unwatched = [];
      const watchElement = service.watchElement;
      const stopWatching = service.stopWatching;
      service.watchElement = (element, ...rest) => {
        this.watched.push(element);
        return watchElement.call(service, element, ...rest);
      };
      service.stopWatching = (element) => {
        this.unwatched.push(element);
        return stopWatching.call(service, element);
      };
    });

    test('it stops watching the element when it is removed', async function (assert) {
      class State {
        @tracked isShown = true;
      }
      const state = new State();
      const onEnter = () => {};

      await render(
        <template>
          {{#if state.isShown}}
            <div
              class="sentinel"
              {{inViewport onEnter=onEnter viewportSpy=true}}
            ></div>
          {{/if}}
        </template>,
      );

      const element = document.querySelector('.sentinel');
      assert.deepEqual(this.unwatched, []);

      state.isShown = false;
      await settled();

      assert.deepEqual(this.unwatched, [element]);
    });

    test('it keeps the watcher when only a callback changes', async function (assert) {
      class State {
        @tracked onEnter = () => assert.step('first callback');
      }
      const state = new State();

      await render(
        <template>
          <div class="infinity-container">
            <div class="item"></div>
            <div class="item"></div>
            <div class="item"></div>
            <div
              class="sentinel"
              {{inViewport onEnter=state.onEnter viewportSpy=true}}
            ></div>
          </div>
        </template>,
      );

      let hasEntered = false;
      state.onEnter = () => {
        hasEntered = true;
        assert.step('second callback');
      };
      await settled();

      document.querySelector('.sentinel').scrollIntoView(false);
      await waitUntil(() => hasEntered);

      assert.strictEqual(this.watched.length, 1, 'watched once');
      assert.deepEqual(this.unwatched, [], 'never unwatched');
      assert.verifySteps(['second callback']);
    });

    test('it watches again when the options change', async function (assert) {
      class State {
        @tracked bottom = 0;
      }
      const state = new State();
      const onEnter = () => {};

      await render(
        <template>
          <div
            class="sentinel"
            {{inViewport
              onEnter=onEnter
              viewportSpy=true
              viewportTolerance=(hash bottom=state.bottom)
            }}
          ></div>
        </template>,
      );

      const element = document.querySelector('.sentinel');
      state.bottom = 100;
      await settled();

      assert.deepEqual(this.watched, [element, element]);
      assert.deepEqual(this.unwatched, [element]);
    });
  });

  test('it registers the service when the app has not', async function (assert) {
    assert.notOk(this.owner.factoryFor('service:in-viewport'));
    let hasEntered = false;
    const onEnter = () => (hasEntered = true);

    await render(
      <template>
        <div class="sentinel" {{inViewport onEnter=onEnter}}></div>
      </template>,
    );
    await waitUntil(() => hasEntered);

    assert.ok(
      this.owner.lookup('service:in-viewport') instanceof InViewportService,
    );
  });

  test("it uses the app's service when the app registers one", async function (assert) {
    class AppInViewportService extends InViewportService {}
    this.owner.register('service:in-viewport', AppInViewportService);
    let hasEntered = false;
    const onEnter = () => (hasEntered = true);

    await render(
      <template>
        <div class="sentinel" {{inViewport onEnter=onEnter}}></div>
      </template>,
    );
    await waitUntil(() => hasEntered);

    assert.ok(
      this.owner.lookup('service:in-viewport') instanceof AppInViewportService,
    );
  });
});
