package com.buysell.api.listing;

import com.buysell.api.common.ApiException;
import com.buysell.api.user.CurrentUser;
import jakarta.persistence.criteria.Predicate;
import java.math.BigDecimal;
import java.util.*;
import org.springframework.data.domain.*;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

@Service
@Transactional
public class ListingService {
    private static final int MAX_IMAGES = 6;

    public record Filter(String q, Short categoryId, Condition condition, String city,
                         BigDecimal minPrice, BigDecimal maxPrice, Long sellerId, Status status) {}

    private final ListingRepository listings;
    private final CategoryRepository categories;
    private final ImageStorage storage;
    private final CurrentUser current;
    private final JdbcTemplate jdbc;

    public ListingService(ListingRepository listings, CategoryRepository categories, ImageStorage storage,
                          CurrentUser current, JdbcTemplate jdbc) {
        this.listings = listings;
        this.categories = categories;
        this.storage = storage;
        this.current = current;
        this.jdbc = jdbc;
    }

    /** A null status in the filter means "everything" and is only passed for admins and owners. */
    @Transactional(readOnly = true)
    public PageDto<ListingDto> search(Filter f, String sort, int page) {
        Sort order = switch (sort) {
            case "price_asc" -> Sort.by("price").ascending();
            case "price_desc" -> Sort.by("price").descending();
            default -> Sort.by(Sort.Order.desc("featured"), Sort.Order.desc("createdAt"));
        };
        return toPage(listings.findAll(spec(f), PageRequest.of(Math.max(page, 0), 20, order.and(Sort.by("id")))));
    }

    @Transactional(readOnly = true)
    public PageDto<ListingDto> favorites(int page) {
        return toPage(listings.findFavorites(current.id(), PageRequest.of(Math.max(page, 0), 20)));
    }

    public ListingDto view(Long id) {
        Listing l = find(id);
        boolean privileged = current.isAdmin() || l.getSeller().getId().equals(current.id());
        if (l.getStatus() == Status.REMOVED && !privileged) throw ApiException.notFound("Listing");
        if (!privileged) listings.addView(id);
        return ListingDto.of(l, favoriteIds().contains(id));
    }

    public ListingDto create(ListingRequest r) {
        Listing l = new Listing();
        l.setSeller(current.get());
        apply(l, r);
        return ListingDto.of(listings.save(l), false);
    }

    public ListingDto update(Long id, ListingRequest r) {
        Listing l = owned(id);
        apply(l, r);
        return ListingDto.of(l, favoriteIds().contains(id));
    }

    public void setSold(Long id, boolean sold) {
        Listing l = owned(id);
        if (l.getStatus() == Status.REMOVED) throw ApiException.badRequest("This listing was removed by an admin");
        l.setStatus(sold ? Status.SOLD : Status.ACTIVE);
    }

    public void delete(Long id) {
        Listing l = find(id);
        if (!current.isAdmin() && !l.getSeller().getId().equals(current.id())) throw forbidden();
        List<String> files = l.getImages().stream().map(ListingImage::getFileName).toList();
        listings.delete(l);
        listings.flush();
        files.forEach(storage::delete);
    }

    public ListingDto addImage(Long id, MultipartFile file) {
        Listing l = owned(id);
        if (l.getImages().size() >= MAX_IMAGES) throw ApiException.badRequest("A listing can have up to 6 images");
        l.getImages().add(new ListingImage(l, storage.save(file)));
        listings.flush();
        return ListingDto.of(l, false);
    }

    public void deleteImage(Long id, Long imageId) {
        Listing l = owned(id);
        ListingImage image = l.getImages().stream().filter(i -> i.getId().equals(imageId)).findFirst()
                .orElseThrow(() -> ApiException.notFound("Image"));
        l.getImages().remove(image);
        listings.flush();
        storage.delete(image.getFileName());
    }

    public void setFavorite(Long id, boolean on) {
        find(id);
        if (on) {
            jdbc.update("insert into favorites (user_id, listing_id) values (?, ?) on conflict do nothing",
                    current.id(), id);
        } else {
            jdbc.update("delete from favorites where user_id = ? and listing_id = ?", current.id(), id);
        }
    }

    public Listing find(Long id) {
        return listings.findById(id).orElseThrow(() -> ApiException.notFound("Listing"));
    }

    private Listing owned(Long id) {
        Listing l = find(id);
        if (!l.getSeller().getId().equals(current.id())) throw forbidden();
        return l;
    }

    private static ApiException forbidden() {
        return new ApiException(HttpStatus.FORBIDDEN, "You can only change your own listings");
    }

    private Set<Long> favoriteIds() {
        return new HashSet<>(jdbc.queryForList(
                "select listing_id from favorites where user_id = ?", Long.class, current.id()));
    }

    private PageDto<ListingDto> toPage(Page<Listing> result) {
        Set<Long> favorites = favoriteIds();
        return new PageDto<>(
                result.getContent().stream().map(l -> ListingDto.of(l, favorites.contains(l.getId()))).toList(),
                result.getNumber(), result.hasNext(), result.getTotalElements());
    }

    private void apply(Listing l, ListingRequest r) {
        l.setCategory(categories.findById(r.categoryId())
                .orElseThrow(() -> ApiException.badRequest("Unknown category")));
        l.setName(r.name().trim());
        l.setItemType(r.itemType().trim());
        l.setBrand(r.brand());
        l.setCondition(r.condition());
        l.setUsageDetails(r.usageDetails());
        l.setDescription(r.description());
        l.setPrice(r.price());
        l.setNegotiable(r.negotiable());
        l.setCity(r.city().trim());
        if ((r.latitude() == null) != (r.longitude() == null)) {
            throw ApiException.badRequest("Latitude and longitude must be sent together");
        }
        l.setLocation(r.latitude(), r.longitude());
        l.setContactPhone(r.contactPhone());
        l.setContactEmail(r.contactEmail());
        l.setWhatsapp(r.whatsapp());
    }

    private static Specification<Listing> spec(Filter f) {
        return (root, query, cb) -> {
            List<Predicate> p = new ArrayList<>();
            if (f.status() != null) p.add(cb.equal(root.get("status"), f.status()));
            if (f.sellerId() != null) p.add(cb.equal(root.get("seller").get("id"), f.sellerId()));
            if (f.categoryId() != null) p.add(cb.equal(root.get("category").get("id"), f.categoryId()));
            if (f.condition() != null) p.add(cb.equal(root.get("condition"), f.condition()));
            if (f.minPrice() != null) p.add(cb.greaterThanOrEqualTo(root.get("price"), f.minPrice()));
            if (f.maxPrice() != null) p.add(cb.lessThanOrEqualTo(root.get("price"), f.maxPrice()));
            if (f.city() != null && !f.city().isBlank()) {
                p.add(cb.like(cb.lower(root.get("city")), contains(f.city()), '\\'));
            }
            if (f.q() != null && !f.q().isBlank()) {
                String like = contains(f.q());
                p.add(cb.or(
                        cb.like(cb.lower(root.get("name")), like, '\\'),
                        cb.like(cb.lower(root.get("brand")), like, '\\'),
                        cb.like(cb.lower(root.get("itemType")), like, '\\')));
            }
            return cb.and(p.toArray(Predicate[]::new));
        };
    }

    private static String contains(String s) {
        return "%" + s.trim().toLowerCase().replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_") + "%";
    }
}
