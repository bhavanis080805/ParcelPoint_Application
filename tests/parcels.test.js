const test = require("node:test");
const assert = require("node:assert/strict");

const {
  initialParcels,
  summarize,
  zoneOccupancy,
  filterParcels,
  registerParcel,
  toggleCollection
} = require("../site/parcels.js");

const sample = {
  label: "Notebook box",
  zone: "Zone A",
  type: "Box"
};

test("six seed records: four awaiting, two collected; independent copies", () => {
  let p = initialParcels();

  assert.deepEqual(summarize(p), {
    total: 6,
    awaiting: 4,
    collected: 2
  });

  p[0].status = "Collected";

  assert.equal(initialParcels()[0].status, "Awaiting");
});

test("zone and case-insensitive label or ID search", () => {
  assert.deepEqual(
    filterParcels(initialParcels(), "Zone B", " document ")
      .map(p => p.id),
    ["P103", "P104"]
  );

  assert.equal(
    filterParcels(initialParcels(), "", "p106").length,
    1
  );
});

test("register new awaiting parcel with unique ID", () => {
  let p = initialParcels();
  const next = registerParcel(p, sample);

  assert.equal(next.at(-1).id, "P107");

  assert.deepEqual(summarize(next), {
    total: 7,
    awaiting: 5,
    collected: 2
  });

  assert.equal(p.length, 6);
});

test("reject full zone or invalid label", () => {
  let p = registerParcel(registerParcel(initialParcels(), sample), sample);

  assert.throws(() => registerParcel(p, sample), /full/);

  assert.throws(
    () => registerParcel(initialParcels(), {...sample, label: " "}),
    /valid/
  );
});

test("collection and undo update counts", () => {
  let p = toggleCollection(initialParcels(), "P101");

  assert.deepEqual(summarize(p), {
    total: 6,
    awaiting: 3,
    collected: 3
  });

  assert.deepEqual(
    summarize(toggleCollection(p, "P101")),
    {total: 6, awaiting: 4, collected: 2}
  );
});

test("undo fails when a freed zone has since filled", () => {
  let p = toggleCollection(initialParcels(), "P101");

  for (let i = 0; i < 3; i++) {
    p = registerParcel(p, sample);
  }

  assert.throws(
    () => toggleCollection(p, "P101"),
    /full/
  );
});

// ParcelPoint v2 tests

test("initial zone occupancy uses awaiting parcels only", () => {
  assert.deepEqual(
    zoneOccupancy(initialParcels()),
    [
      {
        zone: "Zone A",
        capacity: 4,
        occupied: 2,
        available: 2,
        utilization: 50,
        status: "Normal"
      },
      {
        zone: "Zone B",
        capacity: 3,
        occupied: 1,
        available: 2,
        utilization: 1 / 3 * 100,
        status: "Normal"
      },
      {
        zone: "Zone C",
        capacity: 3,
        occupied: 1,
        available: 2,
        utilization: 1 / 3 * 100,
        status: "Normal"
      }
    ]
  );
});

test("occupancy status changes at 75% and 100%", () => {
  let p = initialParcels();

  // 2/4 = 50%: Normal
  assert.equal(zoneOccupancy(p)[0].status, "Normal");

  // 3/4 = 75%: Warning
  p = registerParcel(p, sample);

  const warning = zoneOccupancy(p)[0];

  assert.equal(warning.utilization, 75);
  assert.equal(warning.status, "Warning");
  assert.equal(warning.available, 1);

  // 4/4 = 100%: Full
  p = registerParcel(p, sample);

  const full = zoneOccupancy(p)[0];

  assert.equal(full.utilization, 100);
  assert.equal(full.status, "Full");
  assert.equal(full.available, 0);
});

test("awaiting-only filter combines with zone and search", () => {
  const p = initialParcels();

  // Without awaiting-only: P103 and P104.
  assert.deepEqual(
    filterParcels(p, "Zone B", "Document", false)
      .map(item => item.id),
    ["P103", "P104"]
  );

  // With awaiting-only: only P103.
  assert.deepEqual(
    filterParcels(p, "Zone B", "Document", true)
      .map(item => item.id),
    ["P103"]
  );
});

test("occupancy updates after registration, collection and undo", () => {
  let p = initialParcels();

  // Initial Zone A occupancy: 2/4.
  assert.equal(zoneOccupancy(p)[0].occupied, 2);

  // Register: occupancy becomes 3/4.
  p = registerParcel(p, sample);
  assert.equal(zoneOccupancy(p)[0].occupied, 3);

  // Collect P101: occupancy falls to 2/4.
  p = toggleCollection(p, "P101");
  assert.equal(zoneOccupancy(p)[0].occupied, 2);

  // Undo collection: occupancy returns to 3/4.
  p = toggleCollection(p, "P101");
  assert.equal(zoneOccupancy(p)[0].occupied, 3);
});

// TEMPORARY CI FAILURE DEMONSTRATION
test("intentional failure to verify CI deployment protection", () => {
  assert.equal(1, 2, "Expected failure for CI demonstration");
});
