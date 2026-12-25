// Builds a navmesh the way vnavmesh does (same Recast, its default settings) from a triangle
// soup, and answers the two lookups the macro uses with vnavmesh's own logic.
// Compiled and called by ../realmesh.py.
#include <cmath>
#include <cstring>
#include <vector>
#include "DetourNavMesh.h"
#include "DetourNavMeshBuilder.h"
#include "DetourNavMeshQuery.h"
#include "Recast.h"

struct Nav { dtNavMesh* mesh; dtNavMeshQuery* query; };

struct Collect : dtPolyQuery {
    std::vector<dtPolyRef> refs;
    void process(const dtMeshTile*, dtPoly**, dtPolyRef* r, int n) override { refs.insert(refs.end(), r, r + n); }
};

// vnavmesh/NavmeshSettings.cs, in cells of 0.25 y
static const float CS = .25f, CH = .25f, TILE = 128, ORIGIN = -1024;
static const int HEIGHT = 8, CLIMB = 2, RADIUS = 2, BORDER = RADIUS + 3, TILE_CELLS = 512;

static void addTile(dtNavMesh* mesh, int tx, int tz, const float* v, int nv, const int* t, int nt) {
    rcContext ctx(false);
    float bmin[3] = {ORIGIN + tx * TILE - BORDER * CS, 0, ORIGIN + tz * TILE - BORDER * CS};
    float bmax[3] = {ORIGIN + (tx + 1) * TILE + BORDER * CS, 200, ORIGIN + (tz + 1) * TILE + BORDER * CS};
    int w = TILE_CELLS + 2 * BORDER;
    rcHeightfield* hf = rcAllocHeightfield();
    rcCreateHeightfield(&ctx, *hf, w, w, bmin, bmax, CS, CH);
    std::vector<unsigned char> areas(nt, 0);
    rcMarkWalkableTriangles(&ctx, 55.f, v, nv, t, nt, areas.data());
    rcRasterizeTriangles(&ctx, v, nv, t, areas.data(), nt, *hf, CLIMB);
    rcFilterLowHangingWalkableObstacles(&ctx, CLIMB, *hf);
    rcFilterLedgeSpans(&ctx, HEIGHT, CLIMB, *hf);
    rcFilterWalkableLowHeightSpans(&ctx, HEIGHT, *hf);
    rcCompactHeightfield* chf = rcAllocCompactHeightfield();
    rcBuildCompactHeightfield(&ctx, HEIGHT, CLIMB, *hf, *chf);
    rcFreeHeightField(hf);
    rcErodeWalkableArea(&ctx, RADIUS, *chf);
    rcBuildDistanceField(&ctx, *chf);
    rcBuildRegions(&ctx, *chf, BORDER, 64, 400);
    rcContourSet* cset = rcAllocContourSet();
    rcBuildContours(&ctx, *chf, 1.5f, 48, *cset);
    rcPolyMesh* pm = rcAllocPolyMesh();
    rcBuildPolyMesh(&ctx, *cset, 6, *pm);
    rcPolyMeshDetail* dm = rcAllocPolyMeshDetail();
    rcBuildPolyMeshDetail(&ctx, *pm, *chf, 1.5f, .25f, *dm);
    for (int i = 0; i < pm->npolys; i++) pm->flags[i] = 1;
    if (pm->npolys) {
        dtNavMeshCreateParams c;
        memset(&c, 0, sizeof c);
        c.verts = pm->verts; c.vertCount = pm->nverts;
        c.polys = pm->polys; c.polyAreas = pm->areas; c.polyFlags = pm->flags; c.polyCount = pm->npolys; c.nvp = pm->nvp;
        c.detailMeshes = dm->meshes; c.detailVerts = dm->verts; c.detailVertsCount = dm->nverts;
        c.detailTris = dm->tris; c.detailTriCount = dm->ntris;
        c.walkableHeight = 2; c.walkableRadius = .5f; c.walkableClimb = .5f;
        c.tileX = tx; c.tileY = tz; c.tileLayer = 0;
        rcVcopy(c.bmin, pm->bmin); rcVcopy(c.bmax, pm->bmax);
        c.cs = CS; c.ch = CH; c.buildBvTree = true;
        unsigned char* data = nullptr;
        int size = 0;
        if (dtCreateNavMeshData(&c, &data, &size)) mesh->addTile(data, size, DT_TILE_FREE_DATA, 0, nullptr);
    }
    rcFreePolyMeshDetail(dm); rcFreePolyMesh(pm); rcFreeContourSet(cset); rcFreeCompactHeightfield(chf);
}

extern "C" {

void* nav_build(const float* v, int nv, const int* t, int nt, float x0, float z0, float x1, float z1) {
    Nav* n = new Nav;
    n->mesh = dtAllocNavMesh();
    dtNavMeshParams p;
    memset(&p, 0, sizeof p);
    p.orig[0] = p.orig[1] = p.orig[2] = ORIGIN;
    p.tileWidth = p.tileHeight = TILE; p.maxTiles = 256; p.maxPolys = 1 << 14;
    if (dtStatusFailed(n->mesh->init(&p))) return nullptr;
    auto tile = [](float c) { return (int)std::floor((c - ORIGIN) / TILE); };
    for (int tx = tile(x0); tx <= tile(x1); tx++)
        for (int tz = tile(z0); tz <= tile(z1); tz++) addTile(n->mesh, tx, tz, v, nv, t, nt);
    n->query = dtAllocNavMeshQuery();
    n->query->init(n->mesh, 2048);
    return n;
}

void nav_free(void* h) {
    Nav* n = (Nav*)h;
    dtFreeNavMeshQuery(n->query); dtFreeNavMesh(n->mesh);
    delete n;
}

// NavmeshQuery.FindPointOnFloor: every polygon whose *bounding box* touches the box
int nav_floor(void* h, float x, float y, float z, float e, float* out) {
    Nav* n = (Nav*)h;
    dtQueryFilter f;
    Collect c;
    float p[3] = {x, y, z}, half[3] = {e, 2048, e};
    n->query->queryPolygons(p, half, &f, &c);
    bool any = false;
    for (dtPolyRef r : c.refs) {
        float q[3];
        bool over;
        if (dtStatusFailed(n->query->closestPointOnPoly(r, p, q, &over))) continue;
        if (q[1] <= y && (!any || q[1] > out[1])) { any = true; memcpy(out, q, sizeof q); }
    }
    return any;
}

// NavmeshQuery.FindNearestPointOnMesh
int nav_nearest(void* h, float x, float y, float z, float e, float ey, float* out) {
    Nav* n = (Nav*)h;
    dtQueryFilter f;
    dtPolyRef r = 0;
    float p[3] = {x, y, z}, half[3] = {e, ey, e};
    bool over;
    n->query->findNearestPoly(p, half, &f, &r, out, &over);
    if (!r) return 0;
    n->query->closestPointOnPoly(r, p, out, &over);
    return 1;
}

}
