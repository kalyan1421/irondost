/** LB Nagar on the map, with dashed circles for areas we may reach. A picture on purpose: the app gives the real answer for an address. */
export function AreaMap({ className = "" }: { className?: string }) {
  return (
    <figure className={className}>
      <div className="overflow-hidden rounded-3xl border border-ring bg-mist">
        {/* eslint-disable-next-line @next/next/no-img-element -- static export, images are pre-sized WebP */}
        <img
          src="/redesign/area-map.webp"
          alt="Map of south-east Hyderabad: a solid circle on LB Nagar, where IronDost works from, and dashed circles around it for possible pickup areas."
          width={1600}
          height={1200}
          loading="lazy"
          className="block h-auto w-full"
        />
      </div>
      <figcaption className="mt-3 text-muted">The circles are a guide. The IronDost app checks your exact address.</figcaption>
    </figure>
  );
}
