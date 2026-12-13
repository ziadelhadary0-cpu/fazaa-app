import { Injectable } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { CreateOrderDto } from './dto/create-order.dto';

function getDistanceFromLatLonInKm(lat1: number, lon1: number, lat2: number, lon2: number) {
  const R = 6371; 
  const dLat = (lat2 - lat1) * (Math.PI / 180);
  const dLon = (lon2 - lon1) * (Math.PI / 180);
  const a =
    Math.sin(dLat / 2) * Math.sin(dLat / 2) +
    Math.cos(lat1 * (Math.PI / 180)) * Math.cos(lat2 * (Math.PI / 180)) *
    Math.sin(dLon / 2) * Math.sin(dLon / 2);
  const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
  return R * c; 
}

@Injectable()
export class OrdersService {
  constructor(private prisma: PrismaService) {}

  async estimatePrice(createOrderDto: CreateOrderDto) {
    const service = await this.prisma.service.findUnique({ where: { id: createOrderDto.serviceId } });
    const distance = getDistanceFromLatLonInKm(createOrderDto.pickupLat, createOrderDto.pickupLng, createOrderDto.dropLat, createOrderDto.dropLng);
    const pricePerKm = service?.pricePerKm || 10;
    const basePrice = service?.basePrice || 0;
    const totalPrice = basePrice + (distance * pricePerKm);

    return { distance: distance.toFixed(2), totalPrice: totalPrice.toFixed(2) };
  }

  async create(createOrderDto: CreateOrderDto, customerId: string) {
    const service = await this.prisma.service.findUnique({ where: { id: createOrderDto.serviceId } });
    const distance = getDistanceFromLatLonInKm(createOrderDto.pickupLat, createOrderDto.pickupLng, createOrderDto.dropLat, createOrderDto.dropLng);
    const pricePerKm = service?.pricePerKm || 10;
    const basePrice = service?.basePrice || 0;
    const totalPrice = basePrice + (distance * pricePerKm);

    // حساب العمولة والأرباح
    const commissionRate = 0.15; // 15% للشركة
    const commissionAmount = totalPrice * commissionRate;
    const driverEarnings = totalPrice - commissionAmount;

    return this.prisma.order.create({
      data: {
        customerId: customerId,
        serviceId: createOrderDto.serviceId,
        pickupLat: createOrderDto.pickupLat,
        pickupLng: createOrderDto.pickupLng,
        dropLat: createOrderDto.dropLat,
        dropLng: createOrderDto.dropLng,
        distanceKm: distance,
        totalPrice: totalPrice,
        commissionAmount: commissionAmount,
        driverEarnings: driverEarnings,
        status: 'PENDING',
      },
    });
  }

  async findAllForCustomer(customerId: string) {
    return this.prisma.order.findMany({
      where: { customerId: customerId },
      include: { service: true, provider: { include: { user: { select: { name: true, phone: true } } } } },
      orderBy: { createdAt: 'desc' }
    });
  }

  async findAllForAdmin() {
    return this.prisma.order.findMany({
      include: { customer: { select: { name: true, phone: true } }, service: true },
      orderBy: { createdAt: 'desc' },
    });
  }

  async cancelOrder(orderId: string) {
    return this.prisma.order.update({ where: { id: orderId }, data: { status: 'CANCELLED' } });
  }

  async rateOrder(orderId: string, rating: number, review: string) {
    return this.prisma.order.update({ where: { id: orderId }, data: { rating: rating, review: review } });
  }
}