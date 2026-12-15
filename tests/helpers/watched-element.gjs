import Component from '@glimmer/component';
import { tracked } from '@glimmer/tracking';
import { service } from '@ember/service';
import { modifier } from 'ember-modifier';

export default class WatchedElement extends Component {
  @service inViewport;
  @tracked viewportEntered = false;

  watch = modifier((element) => {
    const { onEnter, onExit } = this.inViewport.watchElement(
      element,
      this.args.options,
    );
    onEnter(this.didEnterViewport);
    onExit(this.didExitViewport);

    return () => this.inViewport.stopWatching(element);
  });

  didEnterViewport = () => {
    this.viewportEntered = true;
    this.args.onEnter?.();
  };

  didExitViewport = () => {
    this.viewportEntered = false;
  };

  <template>
    <div
      class="watched {{if this.viewportEntered 'active' 'inactive'}}"
      ...attributes
      {{this.watch}}
    >
      {{yield}}
    </div>
  </template>
}
