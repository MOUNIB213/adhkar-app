// اختبارات قواعد Firestore (L-5) — تُشغَّل بمحاكي Firestore:
//   cd rules-tests && npm install && npm test
// تغطي عزل users، ومسار loginCodes كاملاً، والحالات السلبية
// (list، تمديد العمر، حقول ضخمة/خاطئة النوع بعد H-2).
import { readFileSync } from "node:fs";
import { test, before, after } from "node:test";
import {
  initializeTestEnvironment,
  assertSucceeds,
  assertFails,
} from "@firebase/rules-unit-testing";
import {
  doc,
  setDoc,
  getDoc,
  updateDoc,
  deleteDoc,
  collection,
  getDocs,
  Timestamp,
} from "firebase/firestore";

let env;
const TOKEN = "a".repeat(40);

before(async () => {
  env = await initializeTestEnvironment({
    projectId: "demo-adhkar",
    firestore: {
      rules: readFileSync(new URL("../firestore.rules", import.meta.url), "utf8"),
      host: "127.0.0.1",
      port: 8080,
    },
  });
});

after(async () => {
  await env.cleanup();
});

function pendingDoc(minutes = 5) {
  const now = Date.now();
  return {
    status: "pending",
    createdAt: Timestamp.fromMillis(now),
    expiresAt: Timestamp.fromMillis(now + minutes * 60_000),
  };
}

function confirmFields(overrides = {}) {
  const now = Date.now();
  return {
    status: "confirmed",
    telegramId: 123456789,
    firstName: "Mounib",
    username: "mounibkhaldi",
    confirmedAt: Timestamp.fromMillis(now),
    expiresAt: Timestamp.fromMillis(now + 10 * 60_000),
    ...overrides,
  };
}

test("users: owner only, others and anonymous denied", async () => {
  const alice = env.authenticatedContext("alice").firestore();
  const bob = env.authenticatedContext("bob").firestore();
  const anon = env.unauthenticatedContext().firestore();
  await assertSucceeds(setDoc(doc(alice, "users/alice"), { streak: 3 }));
  await assertSucceeds(getDoc(doc(alice, "users/alice")));
  await assertFails(getDoc(doc(bob, "users/alice")));
  await assertFails(setDoc(doc(bob, "users/alice"), { streak: 9 }));
  await assertFails(getDoc(doc(anon, "users/alice")));
});

test("loginCodes: create pending, get by token, list denied", async () => {
  const anon = env.unauthenticatedContext().firestore();
  await assertSucceeds(setDoc(doc(anon, `loginCodes/${TOKEN}`), pendingDoc()));
  await assertSucceeds(getDoc(doc(anon, `loginCodes/${TOKEN}`)));
  await assertFails(getDocs(collection(anon, "loginCodes")));
});

test("loginCodes: create rejects long life and extra fields", async () => {
  const anon = env.unauthenticatedContext().firestore();
  await assertFails(
    setDoc(doc(anon, `loginCodes/${"b".repeat(40)}`), pendingDoc(60)),
  );
  await assertFails(
    setDoc(doc(anon, `loginCodes/${"c".repeat(40)}`), {
      ...pendingDoc(),
      admin: true,
    }),
  );
  await assertFails(setDoc(doc(anon, "loginCodes/short"), pendingDoc()));
});

test("loginCodes: legitimate confirm passes, then delete", async () => {
  const anon = env.unauthenticatedContext().firestore();
  const ref = doc(anon, `loginCodes/${"d".repeat(40)}`);
  await assertSucceeds(setDoc(ref, pendingDoc()));
  await assertSucceeds(updateDoc(ref, confirmFields()));
  // انتقال ثانٍ مرفوض: الحالة لم تعد pending.
  await assertFails(updateDoc(ref, confirmFields()));
  await assertSucceeds(deleteDoc(ref));
});

test("loginCodes: confirm rejects expiry extension and bad fields (H-2)", async () => {
  const anon = env.unauthenticatedContext().firestore();
  const ref = doc(anon, `loginCodes/${"e".repeat(40)}`);
  await assertSucceeds(setDoc(ref, pendingDoc()));
  const now = Date.now();
  await assertFails(
    updateDoc(
      ref,
      confirmFields({
        expiresAt: Timestamp.fromMillis(now + 365 * 24 * 3600_000),
      }),
    ),
  );
  await assertFails(
    updateDoc(ref, confirmFields({ firstName: "x".repeat(5000) })),
  );
  await assertFails(
    updateDoc(ref, confirmFields({ telegramId: "not-an-int" })),
  );
  await assertFails(updateDoc(ref, confirmFields({ telegramId: -1 })));
  // وما زال التأكيد الشرعي ممكنًا بعد المحاولات الفاشلة.
  await assertSucceeds(updateDoc(ref, confirmFields()));
});

test("default deny: unknown collections closed", async () => {
  const anon = env.unauthenticatedContext().firestore();
  await assertFails(getDoc(doc(anon, "secrets/x")));
  await assertFails(setDoc(doc(anon, "secrets/x"), { a: 1 }));
});
