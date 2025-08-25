;; SkyFi Celestial Contract
;; Space-themed DeFi ecosystem with satellite staking, stellar navigation, and cosmic governance

;; Constants
(define-constant stellar-commander tx-sender)
(define-constant ERR-NOT-COMMANDER (err u2000))
(define-constant ERR-INVALID-ORBIT (err u2001))
(define-constant ERR-INVALID-ALTITUDE (err u2002))
(define-constant ERR-INSUFFICIENT-FUEL (err u2003))
(define-constant ERR-LAUNCH-LOCKED (err u2004))
(define-constant ERR-NO-SATELLITE (err u2005))
(define-constant ERR-BELOW-ATMOSPHERE (err u2006))
(define-constant ERR-SOLAR-STORM (err u2007))

;; Define cosmic token
(define-fungible-token STELLAR-GEM)

;; Space Station Status
(define-data-var station-sealed bool false)
(define-data-var meteor-alert bool false)

;; Cosmic Ecosystem Configuration
(define-data-var fuel-reserve uint u0)
(define-data-var base-thrust-rate uint u500) ;; 5% base propulsion rate
(define-data-var altitude-bonus uint u100) ;; 1% bonus for higher orbits
(define-data-var minimum-launch uint u1000000) ;; Minimum launch altitude
(define-data-var orbit-cycle uint u1440) ;; 24 hour orbit cycle in blocks

;; Galactic Council
(define-map CosmicProposals
    uint  ;; proposal-id
    {
        space-captain: principal,
        mission-plan: (string-utf8 256),
        launch-block: uint,
        orbit-end: uint,
        implemented: bool,
        support-thrusters: uint,
        oppose-thrusters: uint,
        required-thrust: uint
    }
)

(define-data-var proposal-missions uint u0)

;; Enhanced Astronaut Data
(define-map AstronautProfiles
    principal
    {
        total-mass: uint,
        space-pressure: uint,
        energy-index: uint,
        last-landed: uint,
        current-deployed: uint,
        gem-vault: uint,
        cosmic-influence: uint,
        orbit-tier: uint,
        thrust-amplifier: uint
    }
)

(define-map SatelliteDeployments
    principal
    {
        payload-size: uint,
        launch-block: uint,
        last-transmission: uint,
        shield-period: uint,
        orbit-start: (optional uint),
        energy-accumulated: uint
    }
)

(define-map OrbitZones
    uint  ;; orbit tier
    {
        minimum-altitude: uint,
        thrust-multiplier: uint,
        space-features: (list 10 bool)
    }
)

;; Initialize SkyFi space station
(define-public (establish-space-station)
    (begin
        (asserts! (is-eq tx-sender stellar-commander) ERR-NOT-COMMANDER)
        
        ;; Set up orbit zones
        (map-set OrbitZones u1 
            {
                minimum-altitude: u1000000,  ;; Low Earth orbit
                thrust-multiplier: u100,
                space-features: (list true false false false false false false false false false)
            })
        (map-set OrbitZones u2
            {
                minimum-altitude: u5000000,  ;; Medium orbit
                thrust-multiplier: u150,
                space-features: (list true true true false false false false false false false)
            })
        (map-set OrbitZones u3
            {
                minimum-altitude: u10000000, ;; High orbit
                thrust-multiplier: u200,
                space-features: (list true true true true true false false false false false)
            })
        (ok true)
    )
)

;; Enhanced Space Functions

;; Launch into orbital trajectory with shield period
(define-public (launch-into-orbit (altitude uint) (shield-period uint))
    (let
        (
            (current-profile (default-to 
                {
                    total-mass: u0,
                    space-pressure: u0,
                    energy-index: u0,
                    last-landed: u0,
                    current-deployed: u0,
                    gem-vault: u0,
                    cosmic-influence: u0,
                    orbit-tier: u0,
                    thrust-amplifier: u100
                }
                (map-get? AstronautProfiles tx-sender)))
        )
        (asserts! (not (var-get station-sealed)) ERR-SOLAR-STORM)
        (asserts! (>= altitude (var-get minimum-launch)) ERR-BELOW-ATMOSPHERE)
        
        ;; Transfer STX to space station
        (try! (stx-transfer? altitude tx-sender (as-contract tx-sender)))
        
        ;; Calculate orbit zone and thrust amplifier
        (let
            (
                (new-total-altitude (+ (get current-deployed current-profile) altitude))
                (zone-info (get-orbit-zone-info new-total-altitude))
                (shield-multiplier (calculate-shield-multiplier shield-period))
            )
            
            ;; Update satellite deployment
            (map-set SatelliteDeployments
                tx-sender
                {
                    payload-size: altitude,
                    launch-block: stacks-block-height,
                    last-transmission: stacks-block-height,
                    shield-period: shield-period,
                    orbit-start: none,
                    energy-accumulated: u0
                }
            )
            
            ;; Update astronaut profile with new zone info
            (map-set AstronautProfiles
                tx-sender
                (merge current-profile
                    {
                        current-deployed: new-total-altitude,
                        orbit-tier: (get zone-level zone-info),
                        thrust-amplifier: (* (get thrust-multiplier zone-info) shield-multiplier)
                    }
                )
            )
            
            ;; Update station fuel reserve
            (var-set fuel-reserve (+ (var-get fuel-reserve) altitude))
            (ok true)
        )
    )
)

;; Get orbit zone info based on launch altitude
(define-private (get-orbit-zone-info (launch-altitude uint))
    (if (>= launch-altitude u10000000)
        {zone-level: u3, thrust-multiplier: u200}
        (if (>= launch-altitude u5000000)
            {zone-level: u2, thrust-multiplier: u150}
            {zone-level: u1, thrust-multiplier: u100}
        )
    )
)

;; Calculate shield period multiplier
(define-private (calculate-shield-multiplier (shield-period uint))
    (if (>= shield-period u8640)     ;; Extended shielding
        u150                         ;; 1.5x thrust multiplier
        (if (>= shield-period u4320) ;; Standard shielding
            u125                     ;; 1.25x thrust multiplier
            u100                     ;; 1x thrust multiplier (no shielding)
        )
    )
)

;; Begin orbit cycle for landing from space
(define-public (begin-orbit-cycle (altitude uint))
    (let
        (
            (satellite-deployment (unwrap! (map-get? SatelliteDeployments tx-sender) ERR-NO-SATELLITE))
            (current-altitude (get payload-size satellite-deployment))
        )
        (asserts! (>= current-altitude altitude) ERR-INSUFFICIENT-FUEL)
        (asserts! (is-none (get orbit-start satellite-deployment)) ERR-LAUNCH-LOCKED)
        
        ;; Update satellite deployment with orbit cycle
        (map-set SatelliteDeployments
            tx-sender
            (merge satellite-deployment
                {
                    orbit-start: (some stacks-block-height)
                }
            )
        )
        (ok true)
    )
)

;; Land from orbital heights after orbit cycle
(define-public (land-from-orbit)
    (let
        (
            (satellite-deployment (unwrap! (map-get? SatelliteDeployments tx-sender) ERR-NO-SATELLITE))
            (orbit-start (unwrap! (get orbit-start satellite-deployment) ERR-NOT-COMMANDER))
        )
        (asserts! (>= (- stacks-block-height orbit-start) (var-get orbit-cycle)) ERR-LAUNCH-LOCKED)

        ;; Transfer STX back to astronaut from station
        (try! (as-contract (stx-transfer? (get payload-size satellite-deployment) tx-sender tx-sender)))
        
        ;; Update station reserve
        (var-set fuel-reserve (- (var-get fuel-reserve) (get payload-size satellite-deployment)))
        
        ;; Clear satellite deployment
        (map-delete SatelliteDeployments tx-sender)
        
        ;; Update astronaut profile
        (let
            (
                (current-profile (unwrap! (map-get? AstronautProfiles tx-sender) ERR-NOT-COMMANDER))
            )
            (map-set AstronautProfiles
                tx-sender
                (merge current-profile
                    {
                        current-deployed: (- (get current-deployed current-profile) (get payload-size satellite-deployment)),
                        last-landed: stacks-block-height
                    }
                )
            )
        )
        
        (ok true)
    )
)

;; Enhanced energy calculation with space thrust amplifiers
(define-private (calculate-energy (astronaut principal) (blocks uint))
    (let
        (
            (satellite-deployment (unwrap! (map-get? SatelliteDeployments astronaut) u0))
            (astronaut-profile (unwrap! (map-get? AstronautProfiles astronaut) u0))
            (payload-size (get payload-size satellite-deployment))
            (base-rate (var-get base-thrust-rate))
            (amplifier (get thrust-amplifier astronaut-profile))
        )
        (/ (* (* (* payload-size base-rate) amplifier) blocks) u14400000)
    )
)

;; Harvest stellar gems from satellite energy
(define-public (harvest-stellar-gems)
    (let
        (
            (satellite-deployment (unwrap! (map-get? SatelliteDeployments tx-sender) ERR-NO-SATELLITE))
            (blocks-since-transmission (- stacks-block-height (get last-transmission satellite-deployment)))
            (gems-earned (calculate-energy tx-sender blocks-since-transmission))
        )
        (asserts! (> blocks-since-transmission u0) ERR-LAUNCH-LOCKED)
        
        ;; Mint STELLAR-GEM tokens
        (try! (ft-mint? STELLAR-GEM gems-earned tx-sender))
        
        ;; Update satellite deployment transmission time
        (map-set SatelliteDeployments
            tx-sender
            (merge satellite-deployment
                {
                    last-transmission: stacks-block-height,
                    energy-accumulated: (+ (get energy-accumulated satellite-deployment) gems-earned)
                }
            )
        )
        
        ;; Update astronaut profile
        (let
            (
                (current-profile (unwrap! (map-get? AstronautProfiles tx-sender) ERR-NOT-COMMANDER))
            )
            (map-set AstronautProfiles
                tx-sender
                (merge current-profile
                    {
                        gem-vault: (+ (get gem-vault current-profile) gems-earned),
                        cosmic-influence: (+ (get cosmic-influence current-profile) (/ gems-earned u100))
                    }
                )
            )
        )
        
        (ok gems-earned)
    )
)

;; Galactic Council Functions

;; Create cosmic proposal for space governance
(define-public (create-cosmic-proposal (mission-plan (string-utf8 256)) (voting-orbits uint))
    (let
        (
            (astronaut-profile (unwrap! (map-get? AstronautProfiles tx-sender) ERR-NOT-COMMANDER))
            (proposal-id (+ (var-get proposal-missions) u1))
        )
        (asserts! (>= (get cosmic-influence astronaut-profile) u1000000) ERR-NOT-COMMANDER)
        
        (map-set CosmicProposals proposal-id
            {
                space-captain: tx-sender,
                mission-plan: mission-plan,
                launch-block: stacks-block-height,
                orbit-end: (+ stacks-block-height voting-orbits),
                implemented: false,
                support-thrusters: u0,
                oppose-thrusters: u0,
                required-thrust: u1000000
            }
        )
        
        (var-set proposal-missions proposal-id)
        (ok proposal-id)
    )
)

;; Vote on space governance proposal
(define-public (cast-thrust-vote (proposal-id uint) (support-thrust bool))
    (let
        (
            (proposal (unwrap! (map-get? CosmicProposals proposal-id) ERR-INVALID-ORBIT))
            (astronaut-profile (unwrap! (map-get? AstronautProfiles tx-sender) ERR-NOT-COMMANDER))
            (current-influence (get cosmic-influence astronaut-profile))
        )
        (asserts! (< stacks-block-height (get orbit-end proposal)) ERR-NOT-COMMANDER)

        (map-set CosmicProposals proposal-id
            (merge proposal
                {
                    support-thrusters: (if support-thrust (+ (get support-thrusters proposal) current-influence) (get support-thrusters proposal)),
                    oppose-thrusters: (if support-thrust (get oppose-thrusters proposal) (+ (get oppose-thrusters proposal) current-influence))
                }
            )
        )
        (ok true)
    )
)

;; Emergency Space Station Functions

;; Seal station during emergencies
(define-public (seal-station)
    (begin
        (asserts! (is-eq tx-sender stellar-commander) ERR-NOT-COMMANDER)
        (var-set station-sealed true)
        (ok true)
    )
)

;; Open station after emergency
(define-public (open-station)
    (begin
        (asserts! (is-eq tx-sender stellar-commander) ERR-NOT-COMMANDER)
        (var-set station-sealed false)
        (ok true)
    )
)

;; Set meteor alert status
(define-public (set-meteor-alert (alert bool))
    (begin
        (asserts! (is-eq tx-sender stellar-commander) ERR-NOT-COMMANDER)
        (var-set meteor-alert alert)
        (ok true)
    )
)

;; Read-only functions for space data

;; Get astronaut profile information
(define-read-only (get-astronaut-profile (astronaut principal))
    (map-get? AstronautProfiles astronaut)
)

;; Get satellite deployment details
(define-read-only (get-satellite-deployment (astronaut principal))
    (map-get? SatelliteDeployments astronaut)
)

;; Get space station statistics
(define-read-only (get-station-stats)
    {
        total-reserve: (var-get fuel-reserve),
        station-sealed: (var-get station-sealed),
        meteor-alert: (var-get meteor-alert),
        base-thrust-rate: (var-get base-thrust-rate),
        minimum-launch: (var-get minimum-launch),
        orbit-cycle-blocks: (var-get orbit-cycle),
        total-proposals: (var-get proposal-missions)
    }
)

;; Get proposal information
(define-read-only (get-cosmic-proposal (proposal-id uint))
    (map-get? CosmicProposals proposal-id)
)

;; Calculate pending stellar gem rewards
(define-read-only (get-pending-gems (astronaut principal))
    (match (map-get? SatelliteDeployments astronaut)
        satellite-deployment
        (let
            (
                (blocks-since-transmission (- stacks-block-height (get last-transmission satellite-deployment)))
                (pending-gems (calculate-energy astronaut blocks-since-transmission))
            )
            (some pending-gems)
        )
        none
    )
)

;; Check if astronaut can land (orbit cycle complete)
(define-read-only (can-land (astronaut principal))
    (match (map-get? SatelliteDeployments astronaut)
        satellite-deployment
        (match (get orbit-start satellite-deployment)
            orbit-start
            (>= (- stacks-block-height orbit-start) (var-get orbit-cycle))
            false
        )
        false
    )
)