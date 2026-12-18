import type { Metadata } from "next";
import { GuideCards } from "@/components/guide-cards";
import { posts } from "@/lib/posts";
import { site } from "@/lib/site";

export const metadata: Metadata = {
  title: "Laundry, ironing and dry cleaning guides, LB Nagar",
  description:
    "Plain answers about doorstep laundry, ironing and dry cleaning around LB Nagar, Hyderabad: packing a laundry bag, fabric care, how pickup works, areas and billing.",
  alternates: { canonical: "/blog" },
};

const blogJsonLd = {
  "@context": "https://schema.org",
  "@type": "Blog",
  name: `${site.name} guides`,
  url: `${site.url}/blog`,
  publisher: { "@type": "Organization", name: site.name, url: site.url },
  blogPost: posts.map((p) => ({ "@type": "BlogPosting", headline: p.title, url: `${site.url}/blog/${p.slug}`, dateModified: p.updated })),
};

export default function BlogIndex() {
  return (
    <div className="mx-auto max-w-6xl px-4 py-14 sm:px-6 sm:py-20">
      <script type="application/ld+json" dangerouslySetInnerHTML={{ __html: JSON.stringify(blogJsonLd).replace(/</g, "\\u003c") }} />
      <h1 className="font-display text-4xl font-bold tracking-tight sm:text-5xl">Guides</h1>
      <p className="mt-4 text-xl text-muted">Straight answers to what people ask before they hand over their clothes.</p>

      <div className="mt-10">
        <GuideCards headingLevel="h2" />
      </div>
    </div>
  );
}
