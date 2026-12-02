import { Module } from '@nestjs/common';
import { OrderEmailsService } from './order-emails.service.js';

/** New-order emails to the team, sent through Resend. Settings live in BusinessSettings; the key and sender in env. */
@Module({
  providers: [OrderEmailsService],
})
export class OrderEmailsModule {}
