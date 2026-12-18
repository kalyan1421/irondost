-- What stood out in a rating (On time, Stain left…). Additive only: one array column with an empty default.

-- AlterTable
ALTER TABLE "order_ratings" ADD COLUMN     "tags" TEXT[] DEFAULT ARRAY[]::TEXT[];
