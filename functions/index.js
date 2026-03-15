const { onDocumentCreated, onDocumentUpdated } =
  require("firebase-functions/v2/firestore");
const admin = require("firebase-admin");
const Razorpay = require("razorpay");
const crypto = require("crypto");
const { onCall } = require("firebase-functions/v2/https");


admin.initializeApp();

const razorpay = new Razorpay({
  key_id: "rzp_test_SG74cOc35ZyqKm",
  key_secret: "gdzQysq2Ut34sVQnyrXUorKk",
});

/* 🔔 CHAT MESSAGE NOTIFICATION */
exports.sendChatNotification = onDocumentCreated(
  "chats/{chatId}/messages/{msgId}",
  async (event) => {
    const msg = event.data.data();
    if (!msg || !msg.receiverId) return;

    const userDoc = await admin.firestore()
      .collection("users")
      .doc(msg.receiverId)
      .get();

    if (!userDoc.exists) return;

    const token = userDoc.data().fcmToken;
    if (!token) return;

    await admin.messaging().send({
      token,
      notification: {
        title: `New message from ${msg.senderName}`,
        body: msg.text ?? "New message",
      },
    });
  }
);

/* 🎉 ACCEPTED / ❌ REJECTED */
exports.notifyOnRequestStatusChange = onDocumentUpdated(
  "requests/{requestId}",
  async (event) => {
    const before = event.data.before.data();
    const after = event.data.after.data();

    if (before.status === after.status) return;

    const guestId = after.guestId;

    const userDoc = await admin.firestore()
      .collection("users")
      .doc(guestId)
      .get();

    if (!userDoc.exists) return;

    const token = userDoc.data().fcmToken;
    if (!token) return;

    /* 🎉 ACCEPTED */
    if (after.status === "Accepted") {
      const partyId = after.partyId;

      const partyDoc = await admin.firestore()
        .collection("parties")
        .doc(partyId)
        .get();

      const partyName = partyDoc.exists
        ? partyDoc.data().title
        : "a party";

      return admin.messaging().send({
        token,
        notification: {
          title: "🎉 Party Accepted!",
          body: `You are now going to ${partyName}`,
        },
        data: {
          type: "party_accepted",
          partyId: partyId,
        },
      });
    }

    /* ❌ REJECTED */
    if (after.status === "Rejected") {
      return admin.messaging().send({
        token,
        notification: {
          title: "❌ Party Rejected",
          body: "Sorry, your request was not accepted.",
        },
        data: { type: "party_rejected" },
      });
    }
  }
);

/* 📍 NEARBY PARTY ALERT */
exports.notifyNearbyOnPartyCreated = onDocumentCreated(
  "parties/{partyId}",
  async (event) => {
    const party = event.data.data();
    if (!party.location) return;

    const partyLat = party.location.latitude;
    const partyLng = party.location.longitude;

    const usersSnap = await admin.firestore().collection("users").get();

    const tokens = [];

    usersSnap.forEach(doc => {
      const u = doc.data();
      if (!u.location || !u.fcmToken) return;

      const userLat = u.location.latitude;
      const userLng = u.location.longitude;

      const d = getDistanceKm(
        partyLat, partyLng,
        userLat, userLng
      );

      if (d <= 20) {
        tokens.push(u.fcmToken);
      }
    });

    if (tokens.length === 0) return;

    return admin.messaging().sendEachForMulticast({
      tokens,
      notification: {
        title: "🎉 New Party Near You!",
        body: party.title ?? "A party just popped up near you!",
      },
      data: { type: "nearby_party" }
    });
  }
);


/* 📐 DISTANCE HELPERS */
function getDistanceKm(lat1, lon1, lat2, lon2) {
  const R = 6371;
  const dLat = deg2rad(lat2 - lat1);
  const dLon = deg2rad(lon2 - lon1);
  const a =
    Math.sin(dLat/2) * Math.sin(dLat/2) +
    Math.cos(deg2rad(lat1)) *
    Math.cos(deg2rad(lat2)) *
    Math.sin(dLon/2) *
    Math.sin(dLon/2);
  const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1-a));
  return R * c;
}
function deg2rad(deg) { return deg * (Math.PI / 180); }

exports.createPaymentOrder = onCall(async (request) => {
  const { amount, requestId } = request.data;

  const order = await razorpay.orders.create({
    amount: amount * 100,
    currency: "INR",
    receipt: requestId,
  });

  await admin.firestore().collection("requests").doc(requestId).update({
    razorpayOrderId: order.id,
    paymentStatus: "unpaid",
  });

  return order;
});

exports.verifyPayment = onCall(async (request) => {
  const { orderId, paymentId, signature, requestId } = request.data;

  const body = orderId + "|" + paymentId;
  const expected = crypto
    .createHmac("sha256", "gdzQysq2Ut34sVQnyrXUorKk")
    .update(body)
    .digest("hex");

  if (expected !== signature) throw new Error("Invalid signature");

  await admin.firestore().collection("requests").doc(requestId).update({
    paymentStatus: "paid",
    razorpayPaymentId: paymentId,
  });

  return { success: true };
});

exports.refundPayment = onCall(async (request) => {
  const { paymentId, requestId } = request.data;

  await razorpay.payments.refund(paymentId);

  await admin.firestore().collection("requests").doc(requestId).update({
    paymentStatus: "refunded",
    status: "Cancelled",
  });

  return { success: true };
});


