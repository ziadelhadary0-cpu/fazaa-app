import { Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { CreateServiceDto } from './dto/create-service.dto';

@Injectable()
export class ServicesService {
  constructor(private prisma: PrismaService) {}

  async create(createServiceDto: CreateServiceDto) {
    return this.prisma.service.create({
      data: createServiceDto,
    });
  }

  async findAll() {
    return this.prisma.service.findMany({
      orderBy: { createdAt: 'asc' } // عشان يظهرهم بالترتيب
    });
  }

  // دالة تعديل الخدمة (السعر أو الاسم)
  async update(id: string, data: any) {
    const service = await this.prisma.service.findUnique({ where: { id } });
    if (!service) throw new NotFoundException('Service not found');

    return this.prisma.service.update({
      where: { id },
      data: {
        basePrice: data.basePrice,
        pricePerKm: data.pricePerKm,
        name: data.name,
      },
    });
  }
}