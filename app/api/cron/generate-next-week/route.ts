import { timingSafeEqual } from "node:crypto";

import { NextResponse } from "next/server";

import { generateAndStoreNextWeeklyPlan } from "@/lib/weekly-plan-generation";

function isAuthorizedCronRequest(request: Request) {
  const cronSecret = process.env.CRON_SECRET;

  // Fail closed: without a configured secret, no request is authorized.
  // Vercel Cron sends "Authorization: Bearer <CRON_SECRET>" automatically
  // when CRON_SECRET is set in the project environment. A user-agent check
  // is not authentication, since any client can spoof it.
  if (!cronSecret) {
    return false;
  }

  const authHeader = request.headers.get("authorization") ?? "";
  const expected = Buffer.from(`Bearer ${cronSecret}`);
  const provided = Buffer.from(authHeader);

  return provided.length === expected.length && timingSafeEqual(provided, expected);
}

function getAucklandCronWindow() {
  const formatter = new Intl.DateTimeFormat("en-NZ", {
    timeZone: "Pacific/Auckland",
    weekday: "short",
    hour: "2-digit",
    minute: "2-digit",
    hour12: false
  });

  const parts = formatter.formatToParts(new Date());
  const values = Object.fromEntries(parts.map((part) => [part.type, part.value]));

  return {
    weekday: values.weekday,
    hour: values.hour,
    minute: values.minute
  };
}

export async function GET(request: Request) {
  if (!isAuthorizedCronRequest(request)) {
    return NextResponse.json({ error: "Unauthorized cron request." }, { status: 401 });
  }

  const cronWindow = getAucklandCronWindow();

  if (cronWindow.weekday !== "Fri" || cronWindow.hour !== "00") {
    return NextResponse.json({
      ok: true,
      skipped: true,
      reason: "Outside Friday midnight Pacific/Auckland execution hour.",
      cronWindow
    });
  }

  try {
    const result = await generateAndStoreNextWeeklyPlan();

    return NextResponse.json({
      ok: true,
      skipped: false,
      ...result
    });
  } catch (error) {
    const message = error instanceof Error ? error.message : "Failed to generate the next weekly plan.";
    return NextResponse.json({ error: message }, { status: 500 });
  }
}
