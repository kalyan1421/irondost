import Link from "next/link";

export default function NotFound() {
  return (
    <main className="mx-auto flex min-h-dvh max-w-md flex-col items-center justify-center gap-4 px-5 text-center">
      <h1 className="font-heading text-2xl font-bold">Page not found</h1>
      <p className="text-[15px] text-muted">This page does not exist. / ఈ పేజీ లేదు.</p>
      <Link href="/" className="inline-flex min-h-12 items-center rounded-xl bg-primary px-6 font-semibold text-on-primary">
        IronDost Partner
      </Link>
    </main>
  );
}
