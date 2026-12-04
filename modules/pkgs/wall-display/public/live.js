new EventSource("/changes").addEventListener("calendar", (event) => {
  document.querySelector(".calendar").outerHTML = event.data;
});
