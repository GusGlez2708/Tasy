import {onDocumentWritten} from "firebase-functions/v2/firestore";
import * as logger from "firebase-functions/logger";
import * as admin from "firebase-admin";

admin.initializeApp();

export const taskNotification = onDocumentWritten("tasks/{taskId}",
  async (event) => {
    if (!event.data) {
      logger.log("No data associated with the event, skipping.");
      return;
    }

    if (!event.data.after.exists) {
      logger.log(`Task ${event.params.taskId} was deleted, ` +
        "no notification needed.");
      return;
    }

    const taskData = event.data.after.data();

    if (!taskData) {
      logger.log("Task data is undefined, skipping.");
      return;
    }

    logger.info("Processing task:",
      {taskId: event.params.taskId, data: taskData});

    const dueDateStr = taskData.dueDate;
    if (!dueDateStr || typeof dueDateStr !== "string") {
      logger.log(`Task ${event.params.taskId} has no valid due date.`,
        {taskId: event.params.taskId});
      return;
    }

    const dueDate = new Date(dueDateStr);
    const now = new Date();

    if (dueDate > now) {
      logger.info(`Task ${event.params.taskId} requires a notification ` +
        `to be scheduled for ${dueDate}.`);

      // --- Placeholder for future notification logic ---
      /*
      const payload = {
        notification: {
          title: `Reminder: ${taskData.title}`,
          body: taskData.description || "Don't forget about this task!",
        },
      };
      // const userToken = await getUserToken(taskData.userId);
      // if (userToken) {
      //   await admin.messaging().sendToDevice(userToken, payload);
      //   logger.log("Successfully sent notification.");
      // }
      */
      // ----------------------------------------------------
    } else {
      logger.log(`Task ${event.params.taskId}'s due date is in the past, ` +
        "no notification will be sent.", {dueDate: dueDate});
    }
  });
