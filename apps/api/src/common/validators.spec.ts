import { plainToInstance } from 'class-transformer';
import { validateSync } from 'class-validator';
import { RateOrderDto } from '../ratings/rating.dto.js';
import { RecordIntakeDto } from '../orders/order.dto.js';
import { codePointLength } from './validators.js';

describe('MaxCodePoints', () => {
  it('counts an emoji once, as Postgres char_length does', () => {
    expect('👍'.length).toBe(2);
    expect(codePointLength('👍')).toBe(1);
  });

  it('accepts a 500-emoji rating comment and refuses 501', () => {
    const ok = plainToInstance(RateOrderDto, { stars: 5, comment: '👍'.repeat(500) });
    const long = plainToInstance(RateOrderDto, { stars: 5, comment: '👍'.repeat(501) });
    expect(validateSync(ok)).toHaveLength(0);
    expect(validateSync(long).map((e) => e.property)).toEqual(['comment']);
  });

  it('limits the intake note to 300 characters the same way', () => {
    const note = (n: number) => plainToInstance(RecordIntakeDto, { count: 3, note: '🧺'.repeat(n), photoKeys: [] });
    expect(validateSync(note(300))).toHaveLength(0);
    expect(validateSync(note(301)).map((e) => e.property)).toEqual(['note']);
  });
});
