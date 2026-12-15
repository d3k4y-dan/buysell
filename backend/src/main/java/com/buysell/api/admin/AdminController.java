package com.buysell.api.admin;

import com.buysell.api.common.ApiException;
import com.buysell.api.listing.*;
import com.buysell.api.user.*;
import java.util.List;
import java.util.Map;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Sort;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;

/** Access is restricted to ROLE_ADMIN in SecurityConfig. */
@RestController
@RequestMapping("/api/admin")
public class AdminController {
    private final UserRepository users;
    private final ListingRepository listings;
    private final ListingService service;
    private final JdbcTemplate jdbc;

    public AdminController(UserRepository users, ListingRepository listings, ListingService service,
                           JdbcTemplate jdbc) {
        this.users = users;
        this.listings = listings;
        this.service = service;
        this.jdbc = jdbc;
    }

    @GetMapping("/stats")
    public Map<String, Long> stats() {
        return Map.of(
                "users", users.count(),
                "active", listings.countByStatus(Status.ACTIVE),
                "sold", listings.countByStatus(Status.SOLD),
                "openReports", jdbc.queryForObject("select count(*) from reports where not resolved", Long.class));
    }

    @GetMapping("/users")
    public PageDto<UserDto> users(@RequestParam(defaultValue = "") String q,
                                  @RequestParam(defaultValue = "0") int page) {
        var result = users.findByFullNameContainingIgnoreCaseOrEmailContainingIgnoreCase(
                q, q, PageRequest.of(Math.max(page, 0), 20, Sort.by("createdAt").descending()));
        return new PageDto<>(result.map(UserDto::of).getContent(), result.getNumber(), result.hasNext(),
                result.getTotalElements());
    }

    @PutMapping("/users/{id}/blocked")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    @Transactional
    public void block(@PathVariable Long id, @RequestParam boolean value) {
        User u = users.findById(id).orElseThrow(() -> ApiException.notFound("User"));
        if (u.getRole() == Role.ADMIN) throw ApiException.badRequest("Admins cannot be blocked");
        u.setBlocked(value);
        // Blocking also takes the seller's live listings offline. Unblocking leaves them for review.
        if (value) {
            jdbc.update("update listings set status = 'REMOVED' where seller_id = ? and status = 'ACTIVE'", id);
        }
    }

    @GetMapping("/listings")
    public PageDto<ListingDto> listings(@RequestParam(required = false) String q,
                                        @RequestParam(required = false) Status status,
                                        @RequestParam(defaultValue = "0") int page) {
        return service.search(
                new ListingService.Filter(q, null, null, null, null, null, null, status), "newest", page);
    }

    @PutMapping("/listings/{id}/removed")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    @Transactional
    public void remove(@PathVariable Long id, @RequestParam boolean value) {
        service.find(id).setStatus(value ? Status.REMOVED : Status.ACTIVE);
    }

    @PutMapping("/listings/{id}/featured")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    @Transactional
    public void feature(@PathVariable Long id, @RequestParam boolean value) {
        service.find(id).setFeatured(value);
    }

    @GetMapping("/reports")
    public List<Map<String, Object>> reports() {
        return jdbc.queryForList("""
                select r.id, r.reason, r.listing_id as "listingId", l.name as "listingName",
                       u.full_name as "reporter"
                from reports r
                join listings l on l.id = r.listing_id
                join users u on u.id = r.reporter_id
                where not r.resolved order by r.created_at limit 100""");
    }

    @PutMapping("/reports/{id}/resolve")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void resolve(@PathVariable Long id) {
        jdbc.update("update reports set resolved = true where id = ?", id);
    }
}
