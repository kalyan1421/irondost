import { TimeSlot } from '../generated/prisma/enums.js';
import { orderRoute } from './route-order.js';

// Points along a line in Hyderabad, about 1 km apart (0.009° latitude).
const at = (id: string, slot: TimeSlot, km: number | null) => ({
  id,
  slot,
  latitude: km === null ? null : 17.4 + km * 0.009,
  longitude: km === null ? null : 78.45,
});
const ids = (xs: { id: string }[]) => xs.map((x) => x.id);
const HUB = { latitude: 17.4, longitude: 78.45 };

describe('orderRoute', () => {
  it('goes window by window: morning, then noon, then evening', () => {
    const stops = [at('e', TimeSlot.EVENING, 0), at('n', TimeSlot.NOON, 0), at('m', TimeSlot.MORNING, 5)];
    expect(ids(orderRoute(stops, HUB))).toEqual(['m', 'n', 'e']);
  });

  it('visits the nearest stop next within a window, starting from the origin', () => {
    const stops = [at('far', TimeSlot.MORNING, 9), at('mid', TimeSlot.MORNING, 4), at('near', TimeSlot.MORNING, 1)];
    expect(ids(orderRoute(stops, HUB))).toEqual(['near', 'mid', 'far']);
    // Starting at the far end, the order reverses.
    expect(ids(orderRoute(stops, { latitude: 17.4 + 10 * 0.009, longitude: 78.45 }))).toEqual(['far', 'mid', 'near']);
  });

  it('carries on from the last stop of the window before', () => {
    const stops = [at('m', TimeSlot.MORNING, 10), at('n-near-hub', TimeSlot.NOON, 0), at('n-near-m', TimeSlot.NOON, 9)];
    expect(ids(orderRoute(stops, HUB))).toEqual(['m', 'n-near-m', 'n-near-hub']);
  });

  it('puts stops without a map pin last, in window order', () => {
    const stops = [at('x-eve', TimeSlot.EVENING, null), at('a', TimeSlot.EVENING, 2), at('x-mor', TimeSlot.MORNING, null), at('b', TimeSlot.MORNING, 1)];
    expect(ids(orderRoute(stops, HUB))).toEqual(['b', 'a', 'x-mor', 'x-eve']);
  });

  it('keeps the given order for the first stop when there is no origin', () => {
    const stops = [at('first', TimeSlot.MORNING, 8), at('b', TimeSlot.MORNING, 1), at('c', TimeSlot.MORNING, 7)];
    expect(ids(orderRoute(stops, null))).toEqual(['first', 'c', 'b']);
  });

  it('handles an empty day', () => {
    expect(orderRoute([], HUB)).toEqual([]);
  });
});
