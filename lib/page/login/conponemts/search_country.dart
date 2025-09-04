import 'package:flutter/material.dart';
import 'package:okardcare/const/country_data.dart';

class SearchCountry extends StatefulWidget {
  const SearchCountry({super.key});

  @override
  State<SearchCountry> createState() => _SearchCountryState();
}

class _SearchCountryState extends State<SearchCountry> {
  CountryData? selectedCountry;
  CountryData? detectedCountry;
  bool isLoading = true;
  List<CountryData> orderedCountries = [];

  @override
  void initState() {
    super.initState();
    _detectUserCountry();
  }

  Future<void> _detectUserCountry() async {
    try {
      // Try to detect country from IP
      final detected = await IPGeolocationService.getUserCountryFromIP();

      if (mounted) {
        setState(() {
          detectedCountry = detected;
          selectedCountry = detected; // Set detected country as selected

          // Get countries list with detected country first
          orderedCountries = IPGeolocationService.getCountriesWithDetectedFirst(
            detected,
          );

          isLoading = false;
        });

        // Show the modal after detection is complete
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _showCountryPicker();
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          // If detection fails, just show all countries alphabetically
          orderedCountries = IPGeolocationService.getAllCountries();
          isLoading = false;
        });

        // Show the modal even if detection fails
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _showCountryPicker();
        });
      }
    }
  }

  void _showCountryPicker() {
    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        maxChildSize: 1,
        minChildSize: 0.5,
        expand: false,
        builder: (context, scrollController) {
          List<CountryData> filteredCountries = List.from(orderedCountries);

          return StatefulBuilder(
            builder: (context, setStateModal) => Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 0,
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        detectedCountry != null
                            ? 'Select Country (${detectedCountry!.name} detected)'
                            : 'Select Country',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        decoration: InputDecoration(
                          hintText: 'Search country',
                          prefixIcon: const Icon(Icons.search),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 0,
                          ),
                        ),
                        onChanged: (value) {
                          setStateModal(() {
                            if (value.isEmpty) {
                              filteredCountries = List.from(orderedCountries);
                            } else {
                              filteredCountries = orderedCountries
                                  .where(
                                    (country) => country.name
                                        .toLowerCase()
                                        .contains(value.toLowerCase()),
                                  )
                                  .toList();
                            }
                          });
                        },
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    controller: scrollController,
                    itemCount: filteredCountries.length,
                    itemBuilder: (context, index) {
                      final country = filteredCountries[index];
                      final isDetected =
                          detectedCountry != null &&
                          country.code == detectedCountry!.code;

                      return ListTile(
                        leading: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              country.flag,
                              style: const TextStyle(fontSize: 24),
                            ),
                            if (isDetected) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF2D8B7B),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Text(
                                  'Detected',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        title: Text(
                          country.name,
                          style: TextStyle(
                            fontWeight: isDetected
                                ? FontWeight.w600
                                : FontWeight.normal,
                            color: isDetected ? const Color(0xFF2D8B7B) : null,
                          ),
                        ),
                        trailing: Text(
                          country.dialCode,
                          style: TextStyle(
                            fontWeight: FontWeight.w500,
                            color: isDetected
                                ? const Color(0xFF2D8B7B)
                                : const Color(0xFF666666),
                          ),
                        ),
                        onTap: () {
                          // Return the selected country to the previous screen
                          Navigator.pop(context, country);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    ).then((selectedCountry) {
      // Handle the result when modal is closed
      if (selectedCountry != null) {
        setState(() {
          this.selectedCountry = selectedCountry;
        });
        // Navigate back with the selected country
        Navigator.pop(context, selectedCountry);
      } else {
        // If no country was selected, just go back
        Navigator.pop(context);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black.withOpacity(
        0.5,
      ), // Semi-transparent background
      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.white))
          : Container(), // Empty container since modal will show
    );
  }
}
