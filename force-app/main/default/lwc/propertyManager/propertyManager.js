import { LightningElement } from "lwc";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import searchProperties from "@salesforce/apex/PropertySearchController.searchProperties";
import createPropertyWithImages from "@salesforce/apex/PropertySearchController.createPropertyWithImages";

const COLUMNS = [
    {
        label: "Property",
        fieldName: "recordUrl",
        type: "url",
        typeAttributes: { label: { fieldName: "Name" }, target: "_self" },
    },
    { label: "City", fieldName: "City__c" },
    { label: "Type", fieldName: "Type__c" },
    { label: "Furnishing", fieldName: "Furnishing_Status__c" },
    { label: "Status", fieldName: "Status__c" },
    { label: "Rent", fieldName: "Rent__c", type: "currency" },
];
export default class PropertyManager extends LightningElement {
    columns = COLUMNS;
    records = [];
    totalRecords = 0;
    hasMore = false;
    isLoading = false;
    showModal = false;
    isSaving = false;
    filters = {};
    appliedFilters = {};
    cursors = [];
    form = { status: "Available" };
    images = [];
    availabilityOptions = [
        { label: "All", value: "" },
        { label: "Available", value: "Available" },
        { label: "Occupied", value: "Occupied" },
    ];
    furnishingOptions = [
        { label: "All", value: "" },
        { label: "Furnished", value: "Furnished" },
        { label: "Semi-Furnished", value: "Semi-Furnished" },
        { label: "Unfurnished", value: "Unfurnished" },
    ];
    createAvailabilityOptions = this.availabilityOptions.slice(1);
    createFurnishingOptions = this.furnishingOptions.slice(1);
    typeOptions = [
        { label: "Residential", value: "Residential" },
        { label: "Commercial", value: "Commercial" },
    ];
    connectedCallback() {
        this.loadPage();
    }
    get pageNumber() {
        return this.cursors.length + 1;
    }
    get totalPages() {
        return Math.max(1, Math.ceil(this.totalRecords / 25));
    }
    get disablePrevious() {
        return this.cursors.length === 0 || this.isLoading;
    }
    get disableNext() {
        return !this.hasMore || this.isLoading;
    }
    get hasImages() {
        return this.images.length > 0;
    }
    handleFilter(event) {
        this.filters = {
            ...this.filters,
            [event.target.name]: event.detail?.value ?? event.target.value,
        };
    }
    applyFilters() {
        this.appliedFilters = { ...this.filters };
        this.cursors = [];
        this.loadPage();
    }
    async loadPage() {
        this.isLoading = true;
        const cursor = this.cursors.length
            ? this.cursors[this.cursors.length - 1]
            : {};
        try {
            const result = await searchProperties({
                ...this.appliedFilters,
                afterName: cursor.name,
                afterId: cursor.id,
            });
            this.records = result.records.map((row) => ({
                ...row,
                recordUrl: "/" + row.Id,
            }));
            this.totalRecords = result.totalRecords;
            this.hasMore = result.hasMore;
        } catch (error) {
            this.toast("Error", this.message(error), "error");
        } finally {
            this.isLoading = false;
        }
    }
    nextPage() {
        const last = this.records[this.records.length - 1];
        this.cursors = [...this.cursors, { name: last.Name, id: last.Id }];
        this.loadPage();
    }
    previousPage() {
        this.cursors = this.cursors.slice(0, -1);
        this.loadPage();
    }
    openModal() {
        this.showModal = true;
    }
    closeModal() {
        if (!this.isSaving) {
            this.showModal = false;
            this.form = { status: "Available" };
            this.images = [];
        }
    }
    handleForm(event) {
        console.log(JSON.stringify(event.detail.value));
        this.form = {
            ...this.form,
            [event.target.name]: event.detail?.value ?? event.target.value,
        };
    }
    async handleFiles(event) {
        const files = [...event.target.files];
        try {
            const selectedImages = await Promise.all(
                files.map((file) => this.readFile(file)),
            );
            this.images = selectedImages.map((image, index) => ({
                ...image,
                key: `${image.fileName}-${index}`,
            }));
        } catch (error) {
            this.images = [];
            this.toast("Invalid image", error.message, "error");
        }
    }
    readFile(file) {
        return new Promise((resolve, reject) => {
            if (!file.type.startsWith("image/") || file.size > 4500000) {
                reject(new Error("Each file must be an image no larger than 4.5 MB."));
                return;
            }
            const reader = new FileReader();
            reader.onload = () =>
                resolve({
                    fileName: file.name,
                    contentType: file.type,
                    base64Data: reader.result.split(",")[1],
                    previewUrl: reader.result,
                });
            reader.onerror = () => reject(new Error("An image could not be read."));
            reader.readAsDataURL(file);
        });
    }
    removeImage(event) {
        const imageIndex = Number(event.currentTarget.dataset.index);
        this.images = this.images.filter((image, index) => index !== imageIndex);
    }
    async createProperty() {
        const controls = [
            ...this.template.querySelectorAll(
                ".slds-modal lightning-input, .slds-modal lightning-combobox, .slds-modal lightning-textarea",
            ),
        ];
        if (
            !controls.reduce(
                (valid, control) => control.reportValidity() && valid,
                true,
            ) ||
            !this.images.length
        ) {
            this.toast(
                "Missing information",
                "Complete all required fields and select at least one image.",
                "error",
            );
            return;
        }
        const submittedForm = { ...this.form };
        controls
            .filter((control) => control.name)
            .forEach((control) => {
                submittedForm[control.name] = control.value;
            });
        const imagePayload = this.images.map(
            ({ fileName, contentType, base64Data }) => ({
                fileName,
                contentType,
                base64Data,
            }),
        );
        this.isSaving = true;
        try {

            console.log("Creating property with images:", submittedForm, imagePayload);
            await createPropertyWithImages({
                input: submittedForm,
                images: imagePayload,
            });
            this.toast("Success", "Property and images created.", "success");
            this.isSaving = false;
            this.closeModal();
            this.cursors = [];
            this.loadPage();
        } catch (error) {
            this.toast("Error", this.message(error), "error");
        } finally {
            this.isSaving = false;
        }
    }
    message(error) {
        return error?.body?.message || error?.message || "Unexpected error";
    }
    toast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}