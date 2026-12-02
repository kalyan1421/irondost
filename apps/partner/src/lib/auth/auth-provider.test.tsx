import { useQuery } from "@tanstack/react-query";
import { screen, waitFor } from "@testing-library/react";
import userEvent from "@testing-library/user-event";
import { beforeEach, describe, expect, it, vi } from "vitest";
import SignInPage from "@/app/sign-in/page";
import { en } from "@/i18n/en";
import { request } from "@/lib/api/client";
import { apiError, mockApi, renderWithProviders } from "@/test/harness";
import { AuthProvider, useAuth } from "./auth-provider";

const replace = vi.fn();
vi.mock("next/navigation", () => ({ useRouter: () => ({ push: vi.fn(), replace }) }));

/** Which sign-in the site is built with, and a fake Firebase Auth. */
const fb = vi.hoisted(() => ({
  enabled: false,
  dev: true,
  auth: { currentUser: null as null | { uid: string } },
  authListener: null as null | ((user: unknown) => void),
  signInWithPhoneNumber: vi.fn(),
  confirm: vi.fn(),
  signOut: vi.fn(async () => {}),
}));

vi.mock("./firebase", () => ({
  get firebaseEnabled() {
    return fb.enabled;
  },
  get devAuthEnabled() {
    return fb.dev;
  },
  firebaseAuth: () => (fb.enabled ? fb.auth : null),
}));

vi.mock("firebase/auth", () => ({
  onAuthStateChanged: (_auth: unknown, cb: (user: unknown) => void) => {
    fb.authListener = cb;
    return () => {};
  },
  RecaptchaVerifier: class {
    clear() {}
  },
  signInWithPhoneNumber: (...args: unknown[]) => fb.signInWithPhoneNumber(...args),
  signOut: () => fb.signOut(),
}));

const USER = { id: "driver-me", name: "Ravi", phone: "+919876543210", role: "DRIVER" };
const DEV_KEY = "irondost.partner.devPhone";

beforeEach(() => {
  replace.mockReset();
  fb.enabled = false;
  fb.dev = true;
  fb.auth.currentUser = null;
  fb.authListener = null;
  fb.signInWithPhoneNumber.mockReset();
  fb.confirm.mockReset();
  fb.signOut.mockClear();
  window.localStorage.clear();
});

function renderSignIn() {
  return renderWithProviders(
    <AuthProvider>
      <SignInPage />
    </AuthProvider>,
  );
}

describe("Sign-in (development, no SMS)", () => {
  it("accepts a pasted +91 number and only enables sign-in for a valid mobile", async () => {
    mockApi({});
    renderSignIn();
    const user = userEvent.setup();
    const mobile = screen.getByLabelText(en.signIn.mobileLabel);
    const button = screen.getByRole("button", { name: en.signIn.devButton });

    await user.type(mobile, "12345");
    expect(button).toBeDisabled();

    await user.clear(mobile);
    await user.click(mobile);
    await user.paste("+91 98765 43210");
    expect(mobile).toHaveValue("9876543210");
    expect(button).toBeEnabled();
  });

  it("opens a PARTNER session with the dev token and goes to Today", async () => {
    const api = mockApi({ "POST /auth/session": () => USER });
    renderSignIn();
    const user = userEvent.setup();

    await user.type(screen.getByLabelText(en.signIn.mobileLabel), "9876543210");
    await user.click(screen.getByRole("button", { name: en.signIn.devButton }));

    await waitFor(() => expect(replace).toHaveBeenCalledWith("/"));
    const [session] = api.sent("POST", "/auth/session");
    expect(session.body).toEqual({ app: "PARTNER" });
    expect(session.headers.Authorization).toBe("Bearer dev:9876543210");
    expect(window.localStorage.getItem(DEV_KEY)).toBe("9876543210");
  });

  it("explains a number that is not a partner and stays signed out", async () => {
    mockApi({ "POST /auth/session": () => apiError(403, "NOT_REGISTERED", "Not a partner") });
    renderSignIn();
    const user = userEvent.setup();

    await user.type(screen.getByLabelText(en.signIn.mobileLabel), "9876543210");
    await user.click(screen.getByRole("button", { name: en.signIn.devButton }));

    expect(await screen.findByRole("alert")).toHaveTextContent(en.errors.NOT_REGISTERED);
    expect(replace).not.toHaveBeenCalled();
    expect(window.localStorage.getItem(DEV_KEY)).toBeNull();
  });

  it("restores a saved session on load", async () => {
    window.localStorage.setItem(DEV_KEY, "9876543210");
    const api = mockApi({ "POST /auth/session": () => USER });
    renderSignIn();

    await waitFor(() => expect(replace).toHaveBeenCalledWith("/"));
    expect(api.sent("POST", "/auth/session")[0].headers.Authorization).toBe("Bearer dev:9876543210");
  });
});

describe("Sign-in (Firebase phone)", () => {
  beforeEach(() => {
    fb.enabled = true;
    fb.dev = false;
  });

  async function reachCodeStep() {
    fb.signInWithPhoneNumber.mockResolvedValue({ confirm: fb.confirm });
    renderSignIn();
    // Firebase reports no saved user.
    await waitFor(() => expect(fb.authListener).not.toBeNull());
    fb.authListener!(null);
    const user = userEvent.setup();
    await user.type(screen.getByLabelText(en.signIn.mobileLabel), "98765 43210");
    await user.click(screen.getByRole("button", { name: en.signIn.sendCode }));
    await screen.findByLabelText(en.signIn.codeLabel);
    return user;
  }

  it("sends the SMS code to the +91 number", async () => {
    mockApi({});
    await reachCodeStep();
    expect(fb.signInWithPhoneNumber).toHaveBeenCalledWith(fb.auth, "+919876543210", expect.anything());
    expect(screen.getByText("Enter the 6-digit code sent to +91 98765 43210.")).toBeInTheDocument();
  });

  it("says so when the code could not be sent", async () => {
    mockApi({});
    fb.signInWithPhoneNumber.mockRejectedValue(new Error("auth/too-many-requests"));
    renderSignIn();
    const user = userEvent.setup();
    await user.type(screen.getByLabelText(en.signIn.mobileLabel), "9876543210");
    await user.click(screen.getByRole("button", { name: en.signIn.sendCode }));

    expect(await screen.findByRole("alert")).toHaveTextContent(en.signIn.sendFailed);
    expect(screen.getByLabelText(en.signIn.mobileLabel)).toBeInTheDocument();
  });

  it("a wrong SMS code says so and lets the partner try again", async () => {
    mockApi({});
    const user = await reachCodeStep();
    fb.confirm.mockRejectedValue(new Error("auth/invalid-verification-code"));

    await user.type(screen.getByLabelText(en.signIn.codeLabel), "123456");
    await user.click(screen.getByRole("button", { name: en.signIn.verify }));

    expect(await screen.findByRole("alert")).toHaveTextContent(en.signIn.codeWrong);
    expect(screen.getByLabelText(en.signIn.codeLabel)).toBeInTheDocument();
    expect(replace).not.toHaveBeenCalled();
  });

  it("the right code opens the session with the Firebase ID token", async () => {
    const api = mockApi({ "POST /auth/session": () => USER });
    const user = await reachCodeStep();
    fb.confirm.mockResolvedValue({});

    await user.type(screen.getByLabelText(en.signIn.codeLabel), "123456");
    await user.click(screen.getByRole("button", { name: en.signIn.verify }));
    expect(fb.confirm).toHaveBeenCalledWith("123456");

    // Firebase then reports the signed-in user.
    fb.auth.currentUser = { uid: "u1" };
    fb.authListener!({ getIdToken: async () => "firebase-id-token" });

    await waitFor(() => expect(replace).toHaveBeenCalledWith("/"));
    expect(api.sent("POST", "/auth/session")[0].headers.Authorization).toBe("Bearer firebase-id-token");
  });

  it("a staff or customer number is refused and signed out of Firebase again", async () => {
    mockApi({ "POST /auth/session": () => apiError(403, "WRONG_APP", "Wrong app") });
    renderSignIn();
    await waitFor(() => expect(fb.authListener).not.toBeNull());
    fb.auth.currentUser = { uid: "u1" };
    fb.authListener!({ getIdToken: async () => "firebase-id-token" });

    expect(await screen.findByRole("alert")).toHaveTextContent(en.errors.WRONG_APP);
    expect(fb.signOut).toHaveBeenCalled();
    expect(replace).not.toHaveBeenCalled();
  });
});

describe("Expired session", () => {
  function Screen() {
    const { state } = useAuth();
    const q = useQuery({ queryKey: ["probe"], queryFn: () => request("GET", "/me"), enabled: state.status === "signedIn" });
    return <p>{state.status === "signedIn" ? `in:${q.status}` : state.status}</p>;
  }

  it("any 401 from the API signs the partner out", async () => {
    window.localStorage.setItem(DEV_KEY, "9876543210");
    mockApi({
      "POST /auth/session": () => USER,
      "GET /me": () => apiError(401, "UNAUTHORIZED", "Token expired"),
    });
    renderWithProviders(
      <AuthProvider>
        <Screen />
      </AuthProvider>,
    );

    expect(await screen.findByText("signedOut")).toBeInTheDocument();
    expect(window.localStorage.getItem(DEV_KEY)).toBeNull();
  });
});
