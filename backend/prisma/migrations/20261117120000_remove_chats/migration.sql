-- Удаляем уведомления, связанные с удалёнными чатами
DELETE FROM "NotificationRecipient"
WHERE "notificationId" IN (
  SELECT "id" FROM "Notification" WHERE "type" IN ('MESSAGE', 'CHAT')
);
DELETE FROM "Notification" WHERE "type" IN ('MESSAGE', 'CHAT');

-- Пересоздаём NotificationType без MESSAGE и CHAT
ALTER TYPE "NotificationType" RENAME TO "NotificationType_old";
CREATE TYPE "NotificationType" AS ENUM ('SYSTEM', 'WORKOUT', 'NUTRITION');
ALTER TABLE "Notification" ALTER COLUMN "type" DROP DEFAULT;
ALTER TABLE "Notification" ALTER COLUMN "type" TYPE "NotificationType" USING ("type"::text::"NotificationType");
ALTER TABLE "Notification" ALTER COLUMN "type" SET DEFAULT 'SYSTEM';
DROP TYPE "NotificationType_old";

-- Удаляем чаты и сообщения
DROP TABLE "Message";
DROP TABLE "Chat";
DROP TYPE "ChatType";
