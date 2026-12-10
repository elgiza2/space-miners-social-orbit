/** Calls one of the app's backend functions (served by this app under /api/public/fn). */
export const fnUrl = (name: string) => `/api/public/fn/${name}`;

export async function invokeFn<T = any>(
  name: string,
  opts: { body?: unknown } = {},
): Promise<{ data: T | null; error: Error | null }> {
  try {
    const res = await fetch(fnUrl(name), {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify(opts.body ?? {}),
    });
    const text = await res.text();
    let data: any = null;
    try { data = text ? JSON.parse(text) : null; } catch { data = text; }
    if (!res.ok) return { data, error: new Error((data && data.error) || `Request failed (${res.status})`) };
    return { data, error: null };
  } catch (e) {
    return { data: null, error: e instanceof Error ? e : new Error(String(e)) };
  }
}
