import { tracked } from '@glimmer/tracking';

const PAGE_SIZE = 20;

export class InfiniteList {
  @tracked items = Array.from({ length: PAGE_SIZE }, (_, i) => i + 1);

  loadMore = () => {
    const start = this.items.length;
    this.items = [
      ...this.items,
      ...Array.from({ length: PAGE_SIZE }, (_, i) => start + i + 1),
    ];
  };
}
