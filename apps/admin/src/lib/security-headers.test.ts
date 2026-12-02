import { describe, expect, it } from "vitest";
import { contentSecurityPolicy, securityHeaders } from "./security-headers";

function directive(csp: string, name: string): string[] {
  const found = csp.split("; ").find((d) => d.startsWith(`${name} `));
  return found ? found.split(" ").slice(1) : [];
}

describe("contentSecurityPolicy", () => {
  const csp = contentSecurityPolicy({ apiUrl: "https://api.irondost.in/", firebaseAuthDomain: "irondost-app.firebaseapp.com" });

  it("lets the admin reach the API over HTTPS and its realtime socket", () => {
    expect(directive(csp, "connect-src")).toEqual(expect.arrayContaining(["https://api.irondost.in", "wss://api.irondost.in"]));
  });

  it("allows Firebase Auth and reCAPTCHA", () => {
    expect(directive(csp, "connect-src")).toEqual(
      expect.arrayContaining(["https://identitytoolkit.googleapis.com", "https://securetoken.googleapis.com"]),
    );
    expect(directive(csp, "frame-src")).toEqual(expect.arrayContaining(["https://irondost-app.firebaseapp.com", "https://www.google.com/recaptcha/"]));
    expect(directive(csp, "script-src")).toContain("https://www.gstatic.com/recaptcha/");
  });

  it("refuses framing, plugins and eval in production", () => {
    expect(directive(csp, "frame-ancestors")).toEqual(["'none'"]);
    expect(directive(csp, "object-src")).toEqual(["'none'"]);
    expect(directive(csp, "script-src")).not.toContain("'unsafe-eval'");
    expect(csp).toContain("upgrade-insecure-requests");
  });

  it("allows eval and the dev socket only in development", () => {
    const dev = contentSecurityPolicy({ apiUrl: "http://localhost:4000", dev: true });
    expect(directive(dev, "script-src")).toContain("'unsafe-eval'");
    expect(directive(dev, "connect-src")).toEqual(expect.arrayContaining(["http://localhost:4000", "ws://localhost:4000"]));
    expect(dev).not.toContain("upgrade-insecure-requests");
  });
});

describe("securityHeaders", () => {
  it("sets the framing, referrer, permissions and sniffing headers", () => {
    const headers = Object.fromEntries(securityHeaders({}).map((h) => [h.key, h.value]));
    expect(headers["X-Frame-Options"]).toBe("DENY");
    expect(headers["Referrer-Policy"]).toBe("strict-origin-when-cross-origin");
    expect(headers["Permissions-Policy"]).toContain("camera=(self)");
    expect(headers["X-Content-Type-Options"]).toBe("nosniff");
  });
});
