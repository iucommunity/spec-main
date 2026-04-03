const z = require("zod");
const {InvalidArgumentError} = require("./common/errors");
const {admin} = require("./common/firebase");
const {withAuth, withAuthAndAppCheck, withAppCheck} = require("./common/middleware");
const {onCall} = require("firebase-functions/https");
const {logger} = require("firebase-functions");

const addCustomVenue = onCall(
    withAuthAndAppCheck(async (request) => {
      const schema = z
          .object({
            title: z.string().nonempty(),
            address: z.string().nonempty(),
            address1: z.string().optional(),
            city: z.string(),
            state: z.string().nonempty(),
            country: z.string().optional(),
            zip_code: z.string().regex(/^\d{5}$/),
            full_address: z.string().nonempty(),
            latitude: z.number(),
            longitude: z.number(),
          })
          .strict();

      try {
        schema.parse(request.data);
      } catch (e) {
        logger.error(e);
        throw new InvalidArgumentError();
      }
      const doc = await admin
          .firestore()
          .collection("custom_venues")
          .add({
            ...request.data,
            user_id: request.auth.uid,
            created_at: admin.firestore.FieldValue.serverTimestamp(),
          });
      return {id: doc.id, data: (await doc.get()).data()};
    }),
);
module.exports = {
  addCustomVenue,
};
