"use server";
import { redirect } from "next/navigation";
import { createClient } from "@/lib/supabase/server";

export async function submitAppFeedbackAction(formData: FormData) {
  const db = await createClient();
  const {
    data: { user },
  } = await db.auth.getUser();
  if (!user) redirect("/login?next=%2Ffeedback");

  const rating = Number(formData.get("rating"));
  const category = String(formData.get("category") || "general");
  const platform = String(formData.get("platform") || "web");
  const title = String(formData.get("title") || "").trim();
  const message = String(formData.get("message") || "").trim();
  const pagePath = String(formData.get("pagePath") || "").trim() || null;

  if (!Number.isInteger(rating) || rating < 1 || rating > 5) {
    redirect("/feedback?error=Please+choose+a+star+rating+from+1+to+5");
  }

  const { error } = await db.rpc("submit_naija_app_feedback", {
    p_rating: rating,
    p_category: category,
    p_platform: platform,
    p_title: title,
    p_message: message,
    p_page_path: pagePath,
  });

  redirect(
    error
      ? `/feedback?error=${encodeURIComponent(error.message)}`
      : "/feedback?sent=1"
  );
}

export async function reviewAppFeedbackAction(formData: FormData) {
  const db = await createClient();
  const {
    data: { user },
  } = await db.auth.getUser();
  if (!user) redirect("/login");

  const feedbackId = String(formData.get("feedbackId") || "");
  const outcome = String(formData.get("outcome") || "");
  const adminNote = String(formData.get("adminNote") || "");

  if (!feedbackId || !["reviewed", "dismissed"].includes(outcome)) {
    redirect("/admin?error=Invalid+feedback+review+request");
  }

  const { error } = await db.rpc("admin_resolve_naija_feedback", {
    p_feedback_id: feedbackId,
    p_outcome: outcome,
    p_admin_note: adminNote,
  });

  redirect(
    error
      ? `/admin?error=${encodeURIComponent(error.message)}`
      : "/admin?feedbackReviewed=1"
  );
}
