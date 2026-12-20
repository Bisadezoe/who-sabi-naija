import { createServerClient, type CookieOptions } from "@supabase/ssr";
import { NextResponse, type NextRequest } from "next/server";

// Pages that need a signed-in user, and pages a signed-in user has no reason to see.
const PROTECTED = ["/dashboard", "/reset-password"];
const GUEST_ONLY = ["/login", "/signup"];
const matches = (path: string, list: string[]) =>
  list.some(p => path === p || path.startsWith(p + "/"));

export async function middleware(request: NextRequest) {
  const { pathname } = request.nextUrl;
  const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
  const key = process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY;

  // Not configured: let public pages render, send protected pages to a clear notice.
  if (!url || !key) {
    if (matches(pathname, PROTECTED)) {
      return NextResponse.redirect(new URL("/login?error=not_configured", request.url));
    }
    return NextResponse.next({ request });
  }

  const hasAuthCookie = request.cookies.getAll().some(c => c.name.startsWith("sb-"));
  if (!hasAuthCookie) {
    if (matches(pathname, PROTECTED)) {
      const target = new URL("/login", request.url);
      target.searchParams.set("next", pathname);
      target.searchParams.set("error", "session_expired");
      return NextResponse.redirect(target);
    }
    return NextResponse.next({ request });
  }

  let response = NextResponse.next({ request });

  const supabase = createServerClient(url, key, {
    cookies: {
      getAll: () => request.cookies.getAll(),
      setAll(cookiesToSet: { name: string; value: string; options: CookieOptions }[]) {
        cookiesToSet.forEach(({ name, value }) => request.cookies.set(name, value));
        response = NextResponse.next({ request });
        cookiesToSet.forEach(({ name, value, options }) => response.cookies.set(name, value, options));
      }
    }
  });

  // getUser() validates the session with Supabase (getSession() alone can be spoofed).
  const { data: { user } } = await supabase.auth.getUser();

  const redirect = (target: URL) => {
    const r = NextResponse.redirect(target);
    // Carry over any refreshed session cookies.
    response.cookies.getAll().forEach(c => r.cookies.set(c));
    return r;
  };

  if (!user && matches(pathname, PROTECTED)) {
    const target = new URL("/login", request.url);
    target.searchParams.set("next", pathname);
    target.searchParams.set("error", "session_expired");
    return redirect(target);
  }
  if (user && matches(pathname, GUEST_ONLY)) {
    return redirect(new URL("/dashboard", request.url));
  }
  return response;
}

export const config = {
  matcher: ["/((?!api/|_next/static|_next/image|favicon.ico|sw.js|manifest.json|offline.html|.*\\.(?:svg|png|jpg|jpeg|gif|webp)$).*)"]
};
