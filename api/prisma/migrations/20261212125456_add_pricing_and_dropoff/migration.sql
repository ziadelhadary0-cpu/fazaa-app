/*
  Warnings:

  - Added the required column `dropLat` to the `Order` table without a default value. This is not possible if the table is not empty.
  - Added the required column `dropLng` to the `Order` table without a default value. This is not possible if the table is not empty.

*/
-- AlterTable
ALTER TABLE "Order" ADD COLUMN     "distanceKm" DOUBLE PRECISION,
ADD COLUMN     "dropLat" DOUBLE PRECISION NOT NULL,
ADD COLUMN     "dropLng" DOUBLE PRECISION NOT NULL;

-- AlterTable
ALTER TABLE "Service" ADD COLUMN     "pricePerKm" DOUBLE PRECISION NOT NULL DEFAULT 10.0;
