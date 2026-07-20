# Test Plan

## Automated Apex

- First page returns exactly 25 of 30 records and reports another page.
- Second keyset page returns the remaining five.
- Availability, furnishing, and price filters return correct totals.
- Property and at least one ContentDocumentLink commit together.
- Missing image is rejected and no Property commits.
- Two new maintenance requests balance across vendors when one starts busier.
- Empty invocations and no-vendor state exit safely.

## Flow acceptance tests

1. Assign a tenant to an Available property while changing Status to Occupied; confirm one Task with subject `Generate lease agreement` is created. Edit Description and confirm no duplicate Task.
2. Create a lease ending more than 30 days ahead; use Flow scheduled-path monitoring to confirm an interview is scheduled for End Date minus 30 days. Update End Date and confirm the schedule moves.
3. Create several vendors and active maintenance requests with unequal counts; create a new request and confirm assignment to the least-loaded vendor.
4. Confirm Completed and Cancelled requests do not affect workload.

## Validation tests

- Reject non-positive property rent and agreed rent.
- Reject End Date on or before Start Date.
- Reject Occupied without Tenant and Tenant with Available.
- Reject standard/API property insert without the internal image guard.
- Reject non-image and over-4.5-MB image uploads.

## Analytics

Create leases across the 30-day boundary, maintenance requests in all four statuses, and both Available/Occupied properties. Confirm the three dashboard components match source report counts.
