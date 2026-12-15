# ember-in-viewport
*Detect if an Ember View or Component is in the viewport @ 60FPS*

**[ember-in-viewport is built and maintained by DockYard, contact us for expert Ember.js consulting](https://dockyard.com/ember-consulting)**.

[Read the blogpost](https://medium.com/delightful-ui-for-ember-apps/creating-an-ember-cli-addon-detecting-ember-js-components-entering-or-leaving-the-viewport-7d95ceb4f5ed)

![Download count all time](https://img.shields.io/npm/dt/ember-in-viewport.svg)
[![npm version](https://badge.fury.io/js/ember-in-viewport.svg)](http://badge.fury.io/js/ember-in-viewport)
[![GitHub Actions Build Status](https://img.shields.io/github/workflow/status/DockYard/ember-in-viewport/CI/master)](https://github.com/DockYard/ember-in-viewport/actions/workflows/ci.yml?query=branch%3Amaster)
[![Ember Observer Score](http://emberobserver.com/badges/ember-in-viewport.svg)](http://emberobserver.com/addons/ember-in-viewport)

This Ember addon adds a simple, highly performant Service or modifier to your app. This library will allow you to check if a `Component` or DOM element has entered the browser's viewport. By default, this uses the `IntersectionObserver` API if it detects it the DOM element is in your user's browser – failing which, it falls back to using `requestAnimationFrame`, then if not available, the Ember run loop and event listeners.

We utilize pooling techniques to reuse Intersection Observers and rAF observers in order to make your app as performant as possible and do as little works as possible.

## Demo or examples
- Demo app (`pnpm start`): https://github.com/DockYard/ember-in-viewport/tree/master/demo-app
- Use with Ember [Modifiers](#modifiers) and [@ember/render-modifiers](https://github.com/emberjs/ember-render-modifiers)
- Use with [Native Classes](#classes)
- [ember-infinity](https://github.com/ember-infinity/ember-infinity)
- [ember-light-table](https://github.com/offirgolan/ember-light-table)
- Tracking advertisement impressions
- Occlusion culling


# Table of Contents

- [Installation](#installation)
  * [Usage](#usage)
    + [Configuration](#configuration)
    + [Global options](#global-options)
    + [Modifiers](#modifiers)
  * [**IntersectionObserver**'s Browser Support](#intersectionobservers-browser-supportscrollableArea)
    + [Out of the box](#out-of-the-box)
  * [Contributing](#contributing)
  * [Legal](#legal)



# Installation

```
pnpm add ember-in-viewport
```

## Compatibility

- Ember.js v4.12 or above
- Embroider or ember-auto-import v2

This is a [v2 addon](https://rfcs.emberjs.com/id/0507-embroider-v2-package-format/). Apps that merge addons' app trees (classic and Embroider builds) get the `{{in-viewport}}` modifier, the `in-viewport` service and the `viewport-config` initializer as before. In apps that don't, such as ones using a strict resolver, register `ember-in-viewport/services/in-viewport` as `service:in-viewport` and import the modifier directly:

```gjs
import inViewport from 'ember-in-viewport/modifiers/in-viewport';

<template>
  <div {{inViewport onEnter=@loadMore viewportSpy=true}}></div>
</template>
```

## Usage
Usage is simple. First, inject the service to your component and start "watching" DOM elements.

```js
import Component from '@glimmer/component';
import { action } from '@ember/object';
import { service } from '@ember/service';

export default class MyClass extends Component {
  @service inViewport

  @action
  setupInViewport() {
    const loader = document.getElementById('loader');
    const viewportTolerance = { bottom: 200 };
    const { onEnter, _onExit } = this.inViewport.watchElement(loader, { viewportTolerance });
    // pass the bound method to `onEnter` or `onExit`
    onEnter(this.didEnterViewport.bind(this));
  }

  didEnterViewport() {
    // do some other stuff
    this.infinityLoad();
  }

  willDestroy() {
    // need to manage cache yourself
    const loader = document.getElementById('loader');
    this.inViewport.stopWatching(loader);

    super.willDestroy(...arguments);
  }
}
```

```hbs
<ul>
  <li></li>
  ...
</ul>
<div id="loader"></div>
```

You can also use [`Modifiers`](#modifiers) as well.  Using modifiers cleans up the boilerplate needed and is shown in a later example.

### Configuration
To use with the service based approach, simply pass in the options to `watchElement` as the second argument.

```js
import Component from '@glimmer/component';
import { service } from '@ember/service';

export default class MyClass extends Component {
  @service inViewport

  @action
  setupInViewport() {
    const loader = document.getElementById('loader');

    const { onEnter, _onExit } = this.inViewport.watchElement(
      loader,
      {
        viewportTolerance: { bottom: 200 },
        intersectionThreshold: 0.25,
        scrollableArea: '#scrollable-area'
      }
    );
  }
}
```

### Global options

You can set application wide defaults for `ember-in-viewport` in your app (they are still manually overridable inside of a Component). To set new defaults, just add a config object to `config/environment.js`, like so:

```js
module.exports = function(environment) {
  var ENV = {
    // ...
    viewportConfig: {
      viewportUseRAF                  : true,
      viewportSpy                     : false,
      viewportListeners               : [],
      intersectionThreshold           : 0,
      scrollableArea                  : null,
      viewportTolerance: {
        top    : 0,
        left   : 0,
        bottom : 0,
        right  : 0
      }
    }
  };
};

// Note if you want to disable right and left in-viewport triggers, set these values to `Infinity`.
```

### Modifiers

Using with [Modifiers](https://blog.emberjs.com/2019/03/06/coming-soon-in-ember-octane-part-4.html) is easy.

You can either use our built in modifier `{{in-viewport}}` or a more verbose, but potentially more flexible generic modifier. Let's start with the former.

1. Use `{{in-viewport}}` modifier on target element
2. Ensure you have a callbacks in context for enter and/or exit
3. `options` are optional - see [Advanced usage (options)](#advanced-usage-options)

```hbs
<ul class="list">
  <li></li>
  <li></li>
  <div {{in-viewport onEnter=(fn this.onEnter artwork) onExit=this.onExit scrollableArea=".list"}}>
    List sentinel
  </div>
</ul>
```

This modifier is useful for a variety of scenarios where you need to watch a sentinel.  With template only components, functionality like this is even more important!  If you have logic that currently uses the `did-insert` modifier to start watching an element, try this one out!

If you need more than our built in modifier...

1.  Install [@ember/render-modifiers](https://github.com/emberjs/ember-render-modifiers)
2.  Use the `did-insert` hook inside a component
3.  Wire up the component like so

Note - This is in lieu of a `did-enter-viewport` modifier, which we plan on adding in the future.  Compared to the solution below, `did-enter-viewport` won't need a container (`this`) passed to it.  But for now, to start using modifiers, this is the easy path.

```js
import Component from '@glimmer/component';
import { action } from '@ember/object';
import { service } from '@ember/service';

export default class MyClass extends Component {
  @service inViewport

  @action
  setupInViewport() {
    const loader = document.getElementById('loader');
    const viewportTolerance = { bottom: 200 };
    const { onEnter, _onExit } = this.inViewport.watchElement(loader, { viewportTolerance });
    onEnter(this.didEnterViewport.bind(this));
  }

  didEnterViewport() {
    // do some other stuff
    this.infinityLoad();
  }

  willDestroy() {
    // need to manage cache yourself
    const loader = document.getElementById('loader');
    this.inViewport.stopWatching(loader);

    super.willDestroy(...arguments);
  }
}
```

```hbs
<div {{did-insert this.setupInViewport}}>
  {{yield}}
</div>
```

Options as the second argument to `inViewport.watchElement` include:
- `intersectionThreshold: decimal or array`

  Default: 0

  A single number or array of numbers between 0.0 and 1.0.  A value of 0.0 means the target will be visible when the first pixel enters the viewport.  A value of 1.0 means the entire target must be visible to fire the didEnterViewport hook.
  Similarily, [0, .25, .5, .75, 1] will fire didEnterViewport every 25% of the target that is visible.
  (https://developer.mozilla.org/en-US/docs/Web/API/Intersection_Observer_API#Thresholds)

  Some notes:
  - If the target is offscreen, you will get a notification via `didExitViewport` that the target is initially offscreen.  Similarily, this is possible to notify if onscreen when your site loads.
  - If intersectionThreshold is set to anything greater than 0, you will not see `didExitViewport` hook fired due to our use of the `isIntersecting` property.  See last comment here: https://bugs.chromium.org/p/chromium/issues/detail?id=713819 for purpose of `isIntersecting`
  - To get around the above issue and have `didExitViewport` fire, set your `intersectionThreshold` to `[0, 1.0]`.  When set to just `1.0`, when the element is 99% visible and still has isIntersecting as true, when the element leaves the viewport, the element isn't applicable to the observer anymore, so the callback isn't called again.
  - If your intersectionThreshold is set to 0 you will get notified if the target `didEnterViewport` and `didExitViewport` at the appropriate time.

- `scrollableArea: string | HTMLElement`

  Default: null

  A CSS selector for the scrollable area.  e.g. `".my-list"`

- `viewportSpy: boolean`

  Default: `false`

  `viewportSpy: true` is often useful when you have "infinite lists" that need to keep loading more data.
  `viewportSpy: false` is often useful for one time loading of artwork, metrics, etc when the come into the viewport.

  If you support IE11 and detect and run logic `onExit`, then it is necessary to have this `true` to that the requestAnimationFrame watching your sentinel is not torn down.

  When `true`, the library will continually watch the `Component` and re-fire hooks whenever it enters or leaves the viewport. Because this is expensive, this behaviour is opt-in. When false, the intersection observer will only watch the `Component` until it enters the viewport once, and then it unbinds listeners. This reduces the load on the Ember run loop and your application.

  NOTE: If using IntersectionObserver (default), viewportSpy wont put too much of a tax on your application.  However, for browsers (Safari < 12.1) that don't currently support IntersectionObserver, we fallback to rAF.  Depending on your use case, the default of `false` may be acceptable.

- `viewportTolerance: object`

  Default: `{ top: 0, left: 0, bottom: 0, right: 0 }`

  This option determines how accurately the `Component` needs to be within the viewport for it to be considered as entered.  Add bottom margin to preemptively trigger didEnterViewport.

  For IntersectionObserver, this property interpolates to [rootMargin](https://developer.mozilla.org/en-US/docs/Web/API/IntersectionObserver/rootMargin).
  For rAF, this property will use `bottom` tolerance and measure against the height of the container to determine when to trigger didEnterViewport.

  Also, if your sentinel (the watched element) is a zero-height element, ensure that the sentinel actually is able to enter the viewport.


## [**IntersectionObserver**'s Browser Support](https://platform-status.mozilla.org/)

### Out of the box

<table>
    <tr>
        <td>Chrome</td>
        <td>51 <sup>[1]</sup></td>
    </tr>
    <tr>
        <td>Firefox (Gecko)</td>
        <td>55 <sup>[2]</sup></td>
    </tr>
    <tr>
        <td>MS Edge</td>
        <td>15</td>
    </tr>
    <tr>
        <td>Internet Explorer</td>
        <td>Not supported</td>
    </tr>
    <tr>
        <td>Opera <sup>[1]</sup></td>
        <td>38</td>
    </tr>
    <tr>
        <td>Safari</td>
        <td>Safari Technology Preview</td>
    </tr>
    <tr>
        <td>Chrome for Android</td>
        <td>59</td>
    </tr>
    <tr>
        <td>Android Browser</td>
        <td>56</td>
    </tr>
    <tr>
        <td>Opera Mobile</td>
        <td>37</td>
    </tr>
</table>

* [1] [Reportedly available](https://www.chromestatus.com/features/5695342691483648), it didn't trigger the events on initial load and lacks `isIntersecting` until later versions.
* [2] This feature was implemented in Gecko 53.0 (Firefox 53.0 / Thunderbird 53.0 / SeaMonkey 2.50) behind the preference `dom.IntersectionObserver.enabled`.

## Contributing

See the [Contributing](CONTRIBUTING.md) guide for details.

## Legal

[DockYard](http://dockyard.com/ember-consulting), Inc &copy; 2015

[@dockyard](http://twitter.com/dockyard)

[Licensed under the MIT license](http://www.opensource.org/licenses/mit-license.php)

## Contributors

We're grateful to these wonderful contributors who've contributed to `ember-in-viewport`:

[//]: contributor-faces
<a href="https://github.com/poteto"><img src="https://avatars0.githubusercontent.com/u/1390709?v=4" title="poteto" width="80" height="80"></a>
<a href="https://github.com/snewcomer"><img src="https://avatars0.githubusercontent.com/u/7374640?v=4" title="snewcomer" width="80" height="80"></a>
<a href="https://github.com/kellyselden"><img src="https://avatars1.githubusercontent.com/u/602423?v=4" title="kellyselden" width="80" height="80"></a>
<a href="https://github.com/martndemus"><img src="https://avatars2.githubusercontent.com/u/903637?v=4" title="martndemus" width="80" height="80"></a>
<a href="https://github.com/cibernox"><img src="https://avatars2.githubusercontent.com/u/265339?v=4" title="cibernox" width="80" height="80"></a>
<a href="https://github.com/Alinaki"><img src="https://avatars0.githubusercontent.com/u/832780?v=4" title="Alinaki" width="80" height="80"></a>
<a href="https://github.com/bcardarella"><img src="https://avatars0.githubusercontent.com/u/18524?v=4" title="bcardarella" width="80" height="80"></a>
<a href="https://github.com/danorton-cubic-austin"><img src="https://avatars2.githubusercontent.com/u/11525236?v=4" title="danorton-cubic-austin" width="80" height="80"></a>
<a href="https://github.com/michaeldupuisjr"><img src="https://avatars3.githubusercontent.com/u/1060866?v=4" title="michaeldupuisjr" width="80" height="80"></a>
<a href="https://github.com/miguelcobain"><img src="https://avatars1.githubusercontent.com/u/631691?v=4" title="miguelcobain" width="80" height="80"></a>
<a href="https://github.com/offirgolan"><img src="https://avatars2.githubusercontent.com/u/575938?v=4" title="offirgolan" width="80" height="80"></a>
<a href="https://github.com/twokul"><img src="https://avatars2.githubusercontent.com/u/1131196?v=4" title="twokul" width="80" height="80"></a>
<a href="https://github.com/langalex"><img src="https://avatars0.githubusercontent.com/u/2173?v=4" title="langalex" width="80" height="80"></a>
<a href="https://github.com/alvincrespo"><img src="https://avatars0.githubusercontent.com/u/151311?v=4" title="alvincrespo" width="80" height="80"></a>
<a href="https://github.com/blimmer"><img src="https://avatars1.githubusercontent.com/u/630449?v=4" title="blimmer" width="80" height="80"></a>
<a href="https://github.com/duggiefresh"><img src="https://avatars2.githubusercontent.com/u/1206678?v=4" title="duggiefresh" width="80" height="80"></a>
<a href="https://github.com/elidupuis"><img src="https://avatars3.githubusercontent.com/u/196410?v=4" title="elidupuis" width="80" height="80"></a>
<a href="https://github.com/Kjaer"><img src="https://avatars0.githubusercontent.com/u/1381484?v=4" title="Kjaer" width="80" height="80"></a>
<a href="https://github.com/jmurphyau"><img src="https://avatars0.githubusercontent.com/u/445432?v=4" title="jmurphyau" width="80" height="80"></a>
<a href="https://github.com/jeffplang"><img src="https://avatars2.githubusercontent.com/u/102718?v=4" title="jeffplang" width="80" height="80"></a>
<a href="https://github.com/jheth"><img src="https://avatars0.githubusercontent.com/u/222011?v=4" title="jheth" width="80" height="80"></a>
<a href="https://github.com/jpadilla"><img src="https://avatars0.githubusercontent.com/u/83319?v=4" title="jpadilla" width="80" height="80"></a>
<a href="https://github.com/les2"><img src="https://avatars3.githubusercontent.com/u/1066080?v=4" title="les2" width="80" height="80"></a>
<a href="https://github.com/LevelbossMike"><img src="https://avatars3.githubusercontent.com/u/242299?v=4" title="LevelbossMike" width="80" height="80"></a>
<a href="https://github.com/rwjblue"><img src="https://avatars0.githubusercontent.com/u/12637?v=4" title="rwjblue" width="80" height="80"></a>
<a href="https://github.com/vasind"><img src="https://avatars0.githubusercontent.com/u/5652920?v=4" title="vasind" width="80" height="80"></a>
<a href="https://github.com/hybridmuse"><img src="https://avatars0.githubusercontent.com/u/27986936?v=4" title="hybridmuse" width="80" height="80"></a>
<a href="https://github.com/csand"><img src="https://avatars2.githubusercontent.com/u/142865?v=4" title="csand" width="80" height="80"></a>

[//]: contributor-faces
