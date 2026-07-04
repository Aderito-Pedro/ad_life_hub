require "pagy/extras/metadata"
require "pagy/extras/limit"
require "pagy/extras/overflow"

Pagy::DEFAULT[:limit] = 20
Pagy::DEFAULT[:limit_max] = 100
Pagy::DEFAULT[:overflow] = :last_page
