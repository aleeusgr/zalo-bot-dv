Introduction 

A Zalo Bot is an automated account  (bot) that operates on the Zalo platform, allowing interaction with users through messages.  

The bot recognizes a table-reservation request from an incoming Zalo OA text message. 

The LLM returns structured reservation data containing, where available, the date, time, party size, customer name, and any requested changes. 

The application validates the LLM output against a defined schema before using it. 

Missing required reservation fields cause the bot to ask the customer for the missing information. 

Ambiguous or invalid values are not silently accepted and result in a clarification request. 

Customers can correct previously supplied reservation details during the conversation. 

The bot presents the complete interpreted reservation details to the customer before creating the reservation request. 

A reservation request is created only after explicit customer confirmation. 

Reservation state, validation, confirmation, and persistence are handled by deterministic application code rather than by the LLM. 

Non-reservation messages do not create or modify reservation records. 

Automated tests cover successful extraction, missing fields, corrections, ambiguous input, cancellation, and non-reservation messages. 

Known Limitations 

The reservation context has not yet persisted reliably between messages. 

Reservation details supplied across multiple messages may be lost instead of being merged into an existing reservation. 

Follow-up messages such as confirmations, corrections, or additional fields may be interpreted as standalone messages. 

Relative dates such as today and tomorrow are not yet resolved reliably against the message timestamp and venue timezone. 

The bot may ask for information that the customer supplied earlier in the conversation. 

The bot may fall back to a generic LLM response during an incomplete reservation workflow. 

Reservation confirmation and persistence are not yet implemented as a complete deterministic state machine. 

 

Acceptance Criteria (draft) 0.3.0 — Reservation Conversation State and Date Resolution 

The bot maintains a reservation conversation state for each Zalo user while a reservation is being created or modified. 

When a new message is received, the application checks for an existing open reservation associated with that user before interpreting the message. 

If an open reservation exists, its current fields are supplied as context when interpreting the new message. 

Information already collected for an open reservation is preserved unless the customer explicitly changes or removes it. 

A customer can provide reservation details across multiple messages without having to repeat previously supplied information. 

A message containing only additional reservation information, such as "Name is TestUser1, we are 2", updates the existing reservation rather than being interpreted as a new unrelated conversation. 

A short confirmation or correction such as "yes", "actually 3 people", or "make it 7pm" is interpreted relative to the current reservation state rather than as a standalone message. 

The application distinguishes between creating a new reservation and modifying an existing open reservation. 

The bot does not discard an open reservation merely because one message is ambiguous or cannot be classified confidently. 

Relative dates such as "today", "tomorrow", and "the day after tomorrow" are resolved to absolute calendar dates using the incoming message timestamp and the venue's configured timezone. 

Relative dates are resolved by deterministic application code rather than relying on the LLM's internal knowledge of the current date. 

Relative times such as "around 6pm" are normalized to a structured time while retaining ambiguity where relevant. 

The bot never invents a calendar date when the supplied date expression cannot be resolved safely. 

If a date or time expression remains genuinely ambiguous, the bot asks a targeted clarification question rather than requesting all reservation fields again. 

Clarification requests mention only fields that are missing, invalid, or ambiguous. 

The bot does not ask whether the customer wants to make a reservation when an open reservation already exists or the current message clearly continues one. 

The bot does not fall back to generic conversational responses while an active reservation workflow exists unless the customer's message is clearly unrelated to the reservation. 

The LLM is used to extract intent, candidate field values, corrections, and ambiguity from the message; reservation state transitions are handled by deterministic application code. 

The application merges newly extracted reservation fields with the existing reservation state before deciding what response to send. 

After every successful update, the bot can produce a coherent summary of the reservation using the accumulated state rather than only the latest message. 

Once all required reservation fields are known, the bot presents the complete interpreted reservation to the customer for confirmation. 

A reservation is not finalized until the customer explicitly confirms the complete accumulated reservation. 

After explicit confirmation, the reservation is moved out of the open/draft state so subsequent messages do not accidentally modify it without an explicit change request. 

Automated tests cover multi-message field accumulation, relative date resolution, corrections, short confirmations, ambiguous values, missing values, unrelated messages during an open reservation, and modification of an existing reservation. 

 

Testing 

Bot can be accessed here (only using mobile): https://bot.zaloplatforms.com/groups/invite/bot.LziwLzVP 

The prototype runs on local hardware. Ollama must also be running locally for the live responder and smoke test. 

File named secrets should exist and have BOT_TOKEN=your_zalo_bot_token; 

Run get-updates then send a message to it to get your user Id.  

Creating a bot 

The documentation says “Open App”, which I presume is https://developers.zalo.me/app/1377443647856581275/settings 

Then Tìm kiếm OA(search for) Zalo Bot Manager; which I can’t find! 

At the bottom of the page https://docs.zaloplatforms.com/docs/BOT/create_bot 

There is a QR code, following it I realize that for the bot to work, eKYC is required. 

Proceed with the call, hold your face in the frame until numbers appear. 

The numbers need to be read out loud. 

References 

https://docs.zaloplatforms.com/docs/BOT 

https://github.com/topics/zalo-bot 

 

 

 

 

 
