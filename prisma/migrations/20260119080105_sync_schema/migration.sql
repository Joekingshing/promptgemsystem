/*
  Warnings:

  - You are about to drop the column `templateId` on the `Combination` table. All the data in the column will be lost.
  - The `category` column on the `Library` table would be dropped and recreated. This will lead to data loss if there is data in the column.

*/
-- CreateEnum
CREATE TYPE "LibraryCategory" AS ENUM ('MAIN', 'DIFF');

-- DropIndex
DROP INDEX "Combination_templateId_idx";

-- AlterTable
ALTER TABLE "Combination" DROP COLUMN "templateId",
ADD COLUMN     "diffTemplateId" TEXT,
ADD COLUMN     "mainTemplateId" TEXT;

-- AlterTable
ALTER TABLE "Library" ADD COLUMN     "abbreviation" TEXT,
ADD COLUMN     "isRequired" BOOLEAN NOT NULL DEFAULT true,
DROP COLUMN "category",
ADD COLUMN     "category" "LibraryCategory" NOT NULL DEFAULT 'MAIN';

-- CreateIndex
CREATE INDEX "Combination_mainTemplateId_idx" ON "Combination"("mainTemplateId");

-- CreateIndex
CREATE INDEX "Combination_diffTemplateId_idx" ON "Combination"("diffTemplateId");

-- CreateIndex
CREATE INDEX "Library_category_isActive_idx" ON "Library"("category", "isActive");

-- AddForeignKey
ALTER TABLE "Combination" ADD CONSTRAINT "Combination_mainTemplateId_fkey" FOREIGN KEY ("mainTemplateId") REFERENCES "Template"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "Combination" ADD CONSTRAINT "Combination_diffTemplateId_fkey" FOREIGN KEY ("diffTemplateId") REFERENCES "Template"("id") ON DELETE SET NULL ON UPDATE CASCADE;
