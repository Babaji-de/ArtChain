 ArtChain – Digital Art Provenance Tracking Smart Contract

ArtChain is a Clarity smart contract designed to provide a transparent and tamper-proof system for tracking the lifecycle, provenance, and authentication of digital artworks. It ensures that collectors, institutions, and artists can verify authenticity, trace ownership, and manage provenance records securely on-chain.

 Features

Artwork Registry

Create new digital artwork entries with unique IDs.

Record and update status throughout its lifecycle (created, authenticated, exhibited, sold).

Store immutable history of changes (up to 10 historical entries).

Authentication System

Institutions (museums, galleries, auction houses, art critics) can be approved as authenticators.

Approved institutions can authenticate or revoke authentication for artworks.

Multiple authentication layers supported for higher trust.

Provenance & Transparency

Full history of an artwork’s lifecycle available on-chain.

Verification of authenticity against approved authentication institutions.

Access Control

Contract administrator manages approved authentication institutions.

Artists can update the status of their own works.

Authentication only by approved principals.

 Contract Overview
Key Constants

Artwork Status

STATUS_CREATED (u1)

STATUS_AUTHENTICATED (u2)

STATUS_EXHIBITED (u3)

STATUS_SOLD (u4)

Authentication Types

AUTH_MUSEUM (u1)

AUTH_GALLERY (u2)

AUTH_AUCTION_HOUSE (u3)

AUTH_ART_CRITIC (u4)

Error Codes

ERR_UNAUTHORIZED (err u1)

ERR_INVALID_ARTWORK (err u2)

ERR_STATUS_UPDATE_FAILED (err u3)

ERR_INVALID_STATUS (err u4)

ERR_INVALID_AUTHENTICATION (err u5)

ERR_AUTHENTICATION_EXISTS (err u6)

 Public Functions
Function	Description
create-artwork (artwork-id, initial-status)	Creates a new artwork entry with unique ID.
update-artwork-status (artwork-id, new-status)	Updates the artwork’s lifecycle status.
add-authentication-institution (authenticator, auth-type)	Adds a trusted authentication institution (admin only).
add-authentication (artwork-id, auth-type)	Authenticates an artwork by an approved institution.
verify-artwork-authenticity (artwork-id, auth-type)	Checks if an artwork has valid authentication.
revoke-authentication (artwork-id, auth-type)	Revokes authentication (by admin or original authenticator).
get-artwork-history (artwork-id)	Returns the historical record of statuses for an artwork.
get-artwork-status (artwork-id)	Gets the current status of an artwork.
get-authentication-details (artwork-id, auth-type)	Returns authentication details for a given artwork and type.
 Usage Example

Contract Deployment
Deploy ArtChain.clar as the administrator.

Register an Artwork

(contract-call? .ArtChain create-artwork u1001 u1)
;; Creates artwork #1001 with STATUS_CREATED


Approve an Authentication Institution

(contract-call? .ArtChain add-authentication-institution 'SP123... AUTH_GALLERY)
;; Admin adds a gallery as an approved authenticator


Authenticate the Artwork

(contract-call? .ArtChain add-authentication u1001 AUTH_GALLERY)
;; Approved gallery authenticates artwork #1001


Verify Authenticity

(contract-call? .ArtChain verify-artwork-authenticity u1001 AUTH_GALLERY)
;; Returns (ok true) if authenticated


Check Provenance

(contract-call? .ArtChain get-artwork-history u1001)
;; Returns status + timestamp history

 Project Structure
ArtChain/
│── README.md          # Project documentation
│── ArtChain.clar      # Main smart contract

 Security Considerations

Only the contract administrator can approve authentication institutions.

Artwork IDs are constrained to a safe numeric range.

Authentication records cannot be overwritten; revocation is handled via explicit updates.

Prevents self-authentication by contract admin or sender.

 Use Cases

Artists: Register and track provenance of their digital works.

Collectors: Verify authenticity before purchasing.

Institutions: Provide trusted authentication to reduce fraud.

Marketplaces: Integrate provenance checks into sales platforms.

 License

MIT License – open source and available for modification and extension.