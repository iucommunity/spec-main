const {onCall} = require("firebase-functions/https");
const {withAuth} = require("./common/middleware");
const z = require("zod");
const {InvalidArgumentError} = require("./common/errors");
const {admin} = require("./common/firebase");

const createProfile = onCall(
    {/* enforceAppCheck: true */},
    withAuth(async (request) => {
      const schema = z
          .object({
            first_name: z.string().nonempty(),
            last_name: z.string().nonempty(),
            phone_number: z.string().regex(/^\+?[1-9]\d{1,14}$/),
            address: z.string().nonempty(),
            address1: z.string().optional(),
            city: z.string(),
            state: z.string().nonempty(),
            country: z.string().nonempty(),
            zip_code: z.string().regex(/^\d{5}$/),
            full_address: z.string().nonempty(),
            latitude: z.number(),
            longitude: z.number(),
          })
          .strict();
      try {
        schema.parse(request.data);
      } catch (e) {
        throw new InvalidArgumentError();
      }
      await admin
          .firestore()
          .collection("users")
          .doc(request.auth.uid)
          .update({
            ...request.data,
            profile_completed: true,
          });
    }),
);

const updateProfile = onCall(
    {/* enforceAppCheck: true */},
    withAuth(async (request) => {
      const schema = z
          .object({
            first_name: z.string().nonempty(),
            last_name: z.string().nonempty(),
            address: z.string().nonempty(),
            address1: z.string().optional(),
            city: z.string().nonempty(),
            state: z.string().nonempty(),
            zip_code: z.string().regex(/^\d{5}$/),
            full_address: z.string().nonempty(),
            latitude: z.number(),
            longitude: z.number(),
            avatar_url: z.string(),
          })
          .strict();
      try {
        schema.parse(request.data);
      } catch (e) {
        throw new InvalidArgumentError();
      }
      await admin
          .firestore()
          .collection("users")
          .doc(request.auth.uid)
          .update({
            ...request.data,
            profile_completed: true,
          });
    }),
);
module.exports = {
  createProfile,
  updateProfile,
};
