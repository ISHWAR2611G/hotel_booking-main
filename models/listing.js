const mongoose = require("mongoose");
const Schema = mongoose.Schema;

const listingSchema = new Schema({

    title : {
       type : String,
       required : true,
    },
    description : String,
    image : {
        type : String,
        default:"https://unsplash.com/photos/a-tree-grows-on-a-log-in-the-water-qNY60EkL3nE",
        //set : (v) => v ==="" ? "default_link" : v
       set : (v) => v ==="" ? "https://unsplash.com/photos/a-tree-grows-on-a-log-in-the-water-qNY60EkL3nE" : v, 
    },
    price : Number,
    location : String,
    country : String,

});

const Listing = mongoose.model("Listing",listingSchema);
module.exports = Listing;


