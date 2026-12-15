package com.buysell.api.listing;

import java.util.List;

public record PageDto<T>(List<T> items, int page, boolean hasMore, long total) {}
