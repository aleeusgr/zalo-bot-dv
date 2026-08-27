# Changelog 

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.2.0] - 2026-08-25

### Added

* Added Zalo Bot message polling and reply handling.
* Added Ollama integration for processing incoming user messages.
* Added reservation intent recognition for table-booking requests.
* Added structured extraction of reservation date, time, party size, and customer name.
* Added reservation output validation before extracted data is used.
* Added clarification responses when required reservation fields are missing.
* Added handling for non-reservation messages through the general Ollama responder.
* Added diagnostic logging for Ollama requests and responses.
* Added smoke tests for the Ollama integration.
* Added Bats tests for message retrieval, message sending, the responder loop, and Ollama integration.

### Changed

* Updated the responder loop to route reservation messages through the reservation parser before falling back to the general LLM response.
* Updated reservation responses to summarize successfully extracted reservation details.
* Updated Ollama test output so successful tests remain quiet unless verbose mode is enabled.

### Known Limitations

* Reservation context is not yet persisted reliably between messages.
* Reservation details supplied across multiple messages may be lost instead of being merged into an existing reservation.
* Follow-up messages such as confirmations, corrections, or additional fields may be interpreted as standalone messages.
* Relative dates such as `today` and `tomorrow` are not yet resolved reliably against the message timestamp and venue timezone.
* The bot may ask for information that the customer supplied earlier in the conversation.
* The bot may fall back to a generic LLM response during an incomplete reservation workflow.
* Reservation confirmation and persistence are not yet implemented as a complete deterministic state machine.

