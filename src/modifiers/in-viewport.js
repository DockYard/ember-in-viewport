import { assert } from '@ember/debug';
import { action } from '@ember/object';
import { getOwner } from '@ember/owner';
import Modifier from 'ember-modifier';
import deepEqual from 'fast-deep-equal';
import { registerDestructor } from '@ember/destroyable';
import { isDevelopingApp, macroCondition } from '@embroider/macros';
import InViewportService from '../services/in-viewport.js';

const WATCHED_ELEMENTS = macroCondition(isDevelopingApp())
  ? new WeakSet()
  : undefined;

export default class InViewportModifier extends Modifier {
  name = 'in-viewport';

  lastOptions;
  element = null;

  get inViewport() {
    if (!this._inViewport) {
      const owner = getOwner(this);

      // Apps that don't merge the addon's app tree, like ones with a strict
      // resolver, have no `service:in-viewport` unless they register it.
      if (!owner.factoryFor('service:in-viewport')) {
        owner.register('service:in-viewport', InViewportService);
      }

      this._inViewport = owner.lookup('service:in-viewport');
    }

    return this._inViewport;
  }

  modify(element, positional, named) {
    this.element = element;
    this.positional = positional;
    this.named = named;
    this.validateArguments();

    if (!this.didSetup) {
      this.setupWatcher(element);
      registerDestructor(this, () => this.destroyWatcher(element));
      this.didSetup = true;
    } else if (this.hasStaleOptions) {
      this.destroyWatcher(element);
      this.setupWatcher(element);
    }
  }

  get options() {
    // eslint-disable-next-line no-unused-vars
    const { onEnter, onExit, ...options } = this.named;
    return options;
  }

  get hasStaleOptions() {
    return !deepEqual(this.options, this.lastOptions);
  }

  validateArguments() {
    assert(
      `'{{in-viewport}}' does not accept positional parameters. Specify listeners via 'onEnter' / 'onExit'.`,
      this.positional.length === 0,
    );
    assert(
      `'{{in-viewport}}' either expects 'onEnter', 'onExit' or both to be present.`,
      typeof this.named.onEnter === 'function' ||
        typeof this.named.onExit === 'function',
    );
  }

  @action
  onEnter(...args) {
    if (this.named.onEnter) {
      this.named.onEnter.call(null, this.element, ...args);
    }

    if (!this.options.viewportSpy) {
      this.inViewport.stopWatching(this.element);
    }
  }

  @action
  onExit(...args) {
    if (this.named.onExit) {
      this.named.onExit.call(null, this.element, ...args);
    }
  }

  setupWatcher(element) {
    if (macroCondition(isDevelopingApp())) {
      assert(
        `'${element}' is already being watched. Make sure that '{{in-viewport}}' is only used once on this element and that you are not calling 'inViewport.watchElement(element)' in other places.`,
        !WATCHED_ELEMENTS.has(element),
      );
      WATCHED_ELEMENTS.add(element);
    }
    this.inViewport.watchElement(
      element,
      this.options,
      this.onEnter,
      this.onExit,
    );
    this.lastOptions = this.options;
  }

  destroyWatcher(element) {
    if (macroCondition(isDevelopingApp())) {
      WATCHED_ELEMENTS.delete(element);
    }
    this.inViewport.stopWatching(element);
  }
}
