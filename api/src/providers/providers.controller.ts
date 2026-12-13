import { Controller, Get, Post, Body, Patch, Param, UseGuards, Req } from '@nestjs/common';
import { ProvidersService } from './providers.service';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';

@Controller('providers')
@UseGuards(JwtAuthGuard)
export class ProvidersController {
  constructor(private readonly providersService: ProvidersService) {}

  @Post('become')
  becomeProvider(@Body('vehicleType') vehicleType: string, @Req() req: any) {
    return this.providersService.becomeProvider(req.user.userId, vehicleType);
  }

  @Get('pending-orders')
  getPendingOrders() {
    return this.providersService.getPendingOrders();
  }

  @Get('active-orders')
  getActiveOrders(@Req() req: any) {
    return this.providersService.getActiveOrders(req.user.userId);
  }

  @Get('completed-orders')
  getCompletedOrders(@Req() req: any) {
    return this.providersService.getCompletedOrders(req.user.userId);
  }

  @Patch('accept/:orderId')
  acceptOrder(@Param('orderId') orderId: string, @Req() req: any) {
    return this.providersService.acceptOrder(orderId, req.user.userId);
  }

  @Patch('complete/:orderId')
  completeOrder(@Param('orderId') orderId: string, @Req() req: any) {
    return this.providersService.completeOrder(orderId, req.user.userId);
  }

  @Get('all')
  findAllProviders() {
    return this.providersService.findAllProviders();
  }

  // المسار الجديد لتحديث الموقع
  @Patch('location')
  updateLocation(@Body('lat') lat: number, @Body('lng') lng: number, @Req() req: any) {
    return this.providersService.updateLocation(req.user.userId, lat, lng);
  }
}