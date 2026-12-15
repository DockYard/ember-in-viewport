import { tracked } from '@glimmer/tracking';

export class List {
  @tracked items;

  constructor(length = 10) {
    this.items = Array.from({ length }, (_, i) => i);
  }

  loadMore = () => {
    const start = this.items.length;
    this.items = [
      ...this.items,
      ...Array.from({ length: 10 }, (_, i) => start + i),
    ];
  };
}
