import { Controller, Get, Post, Body, UseGuards, Req, Patch, Param } from '@nestjs/common';
import { OrdersService } from './orders.service';
import { CreateOrderDto } from './dto/create-order.dto';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';

@Controller('orders')
@UseGuards(JwtAuthGuard)
export class OrdersController {
  constructor(private readonly ordersService: OrdersService) {}

  @Post('estimate')
  estimateOrder(@Body() createOrderDto: CreateOrderDto) {
    return this.ordersService.estimatePrice(createOrderDto);
  }

  @Post()
  create(@Body() createOrderDto: CreateOrderDto, @Req() req: any) {
    return this.ordersService.create(createOrderDto, req.user.userId);
  }

  @Get()
  findAll(@Req() req: any) {
    return this.ordersService.findAllForCustomer(req.user.userId);
  }

  @Get('admin/all')
  findAllForAdmin() {
    return this.ordersService.findAllForAdmin();
  }

  @Patch('cancel/:id')
  cancelOrder(@Param('id') id: string) {
    return this.ordersService.cancelOrder(id);
  }

  @Patch('rate/:id')
  rateOrder(
    @Param('id') id: string,
    @Body('rating') rating: number,
    @Body('review') review: string,
  ) {
    return this.ordersService.rateOrder(id, rating, review);
  }
}