// MappingTheRealm's own mesh builder and ground lookups, with the same C interface as navmesh.cpp.
// Compiled together with MappingTheRealm.Core's source by ../realmesh.py.
using System.Numerics;
using System.Runtime.InteropServices;
using MappingTheRealm.Geometry;
using MappingTheRealm.Ground;
using MappingTheRealm.Ground.Build;

public static unsafe class Exports
{
    // GroundTiles.Body / MeshSettings
    static readonly BodyParams Body = new();
    static readonly BuilderSettings Settings = new();

    [UnmanagedCallersOnly(EntryPoint = "nav_build")]
    public static nint Build(float* v, int nv, int* t, int nt, float x0, float z0, float x1, float z1)
    {
        try
        {
            Vector3 At(int i) => new(v[3 * i], v[3 * i + 1], v[3 * i + 2]);
            var size = Settings.TileSize;
            var output = new List<(int X, int Z, NavTile? Tile)>();
            for (var tx = (int)MathF.Floor(x0 / size); tx <= (int)MathF.Floor(x1 / size); tx++)
                for (var tz = (int)MathF.Floor(z0 / size); tz <= (int)MathF.Floor(z1 / size); tz++)
                {
                    // GroundTiles.BuildMesh
                    var m = Settings.SoupMargin;
                    var soup = new CollisionSoup.Builder();
                    for (var i = 0; i < nt; i++)
                    {
                        var (a, b, c) = (At(t[3 * i]), At(t[3 * i + 1]), At(t[3 * i + 2]));
                        if (MathF.Max(a.X, MathF.Max(b.X, c.X)) < tx * size - m || MathF.Min(a.X, MathF.Min(b.X, c.X)) > (tx + 1) * size + m ||
                            MathF.Max(a.Z, MathF.Max(b.Z, c.Z)) < tz * size - m || MathF.Min(a.Z, MathF.Min(b.Z, c.Z)) > (tz + 1) * size + m) continue;
                        soup.Add(a, b, c);
                    }
                    var s = soup.Build(Body);
                    if (s.Count == 0) continue;
                    var tile = new TileBuilder(new BodyQueries(s, new CollisionBvh(s), Body), Body, Settings) { MaxParallelism = 1 }
                        .Build(tx, tz, s.Bounds.Min.Y - 1, s.Bounds.Max.Y + 1).Tile;
                    if (tile != null) output.Add((tx, tz, tile));
                }
            var world = new WorldBuilder(Settings.SeamHeightTolerance);
            world.Add(output.Where(o => o.Tile != null).Select(o => ((o.X, o.Z), o.Tile!)).ToList());
            return world.Locator is { } l ? GCHandle.ToIntPtr(GCHandle.Alloc(l)) : 0;
        }
        catch (Exception e) { Console.Error.WriteLine(e); return 0; }
    }

    [UnmanagedCallersOnly(EntryPoint = "nav_free")]
    public static void Free(nint h) => GCHandle.FromIntPtr(h).Free();

    static int Give(Vector3? p, float* o)
    {
        if (p is not { } q) return 0;
        (o[0], o[1], o[2]) = (q.X, q.Y, q.Z);
        return 1;
    }

    // GroundRoutes.Floor, on ground that can be landed on everywhere: the highest floor exactly
    // at (x, z) if there is one, otherwise the highest one around
    [UnmanagedCallersOnly(EntryPoint = "nav_floor")]
    public static int Floor(nint h, float x, float y, float z, float e, float* o)
    {
        var floors = new List<(long Poly, Vector3 Point)>();
        ((PointLocator)GCHandle.FromIntPtr(h).Target!).Floors(new(x, y, z), e, floors);
        floors.Sort(static (a, b) => b.Point.Y.CompareTo(a.Point.Y));
        foreach (var (_, p) in floors) if (p.X == x && p.Z == z) return Give(p, o);
        return Give(floors.Count > 0 ? floors[0].Point : null, o);
    }

    // GroundRoutes.NearestPoint
    [UnmanagedCallersOnly(EntryPoint = "nav_nearest")]
    public static int Nearest(nint h, float x, float y, float z, float e, float ey, float* o) =>
        Give(((PointLocator)GCHandle.FromIntPtr(h).Target!).Nearest(new(x, y, z), new(e), ey, out _, out var p) ? p : null, o);
}

// Only used to read and write MTR's zone cache, which isn't needed here (and it's a NuGet package).
namespace ZstdSharp
{
    sealed class ZstdException : Exception;
    sealed class Compressor(int level) : IDisposable
    {
        public int Level => level;
        public static int GetCompressBound(int n) => n;
        public void SetParameter(Unsafe.ZSTD_cParameter p, int v) { }
        public int Wrap(ReadOnlySpan<byte> s, Span<byte> d) => throw new NotSupportedException();
        public void Dispose() { }
    }
    sealed class Decompressor : IDisposable
    {
        public static ulong GetDecompressedSize(ReadOnlySpan<byte> s) => 0;
        public int Unwrap(ReadOnlySpan<byte> s, Span<byte> d) => throw new NotSupportedException();
        public void Dispose() { }
    }
    namespace Unsafe { enum ZSTD_cParameter { ZSTD_c_checksumFlag } }
}
