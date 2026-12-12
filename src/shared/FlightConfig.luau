-- Flight prototype, distances in studs, time in seconds.
-- Edit src/shared/FlightConfig.luau locally while Rojo is connected.
return table.freeze({
    LaunchHeight = 60,
    Speed = 36,
    Climb = 28,
    Glide = 8,
    Dive = 75,
    Stamina = 100,
    ClimbCost = 12,
    GlideCost = 1,
    Regen = 25,
    PadRadius = 6.25,
    PadCooldown = 1.5,
})
