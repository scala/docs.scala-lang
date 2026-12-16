# frozen_string_literal: true

# Runs html-proofer's CLI unchanged (same arguments as `htmlproofer`), with one
# workaround: html-proofer calls `response.body.delete!("\x00")` on every
# external response, which raises "invalid byte sequence in UTF-8" when a link
# returns a binary body such as a PDF, and aborts the whole check. We scrub
# invalid bytes from the body before html-proofer's own handler sees it.
#
# The body is only otherwise read to verify `#fragment` anchors in HTML pages
# (skipped entirely under --only-4xx; PDFs are re-downloaded separately), so
# scrubbing does not weaken any check.
#
# Remove once html-proofer handles non-UTF-8 bodies itself.

require "html-proofer"

module ScrubExternalResponseBodies
  def initialize(*args)
    super
    # before_request hooks run before html-proofer registers its own
    # on_complete handler, so this callback runs first.
    before_request do |request|
      request.on_complete { |response| response.body&.scrub! }
    end
  end
end

HTMLProofer::Runner.prepend(ScrubExternalResponseBodies)

$stdout.sync = true
# Like the bundled executable: on failures html-proofer itself exits 1.
HTMLProofer::CLI.new.run(ARGV)
